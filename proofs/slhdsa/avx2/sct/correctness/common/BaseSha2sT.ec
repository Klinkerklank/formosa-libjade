require import AllCore.
from Jasmin require import JWord.
require import Array96.
require import Bytes SlhdsaRepr.
require SlhdsaSha2sT.

(* The parameter of every generic proof theory of the implementation for
   the SHA2 parameter sets with n = 16 (SLH-DSA-SHA2-128s/f): the generic
   model R of the family, whose parameter set R.p is any of the family's
   rows of FIPS 205 Table 2 (R.p_family). The specification takes the
   parameter set as an argument, so the lemmas apply it to R.p. A parameter
   set instantiates this theory with its instance Slhdsa<set>I. *)
abstract theory BaseSha2sT.

clone import SlhdsaSha2sT.SlhdsaSha2sT as R.

(* PK.seed as the hash functions take it: the cache holds the SHA-256 state
   of PK.seed (the SHA-512 half is unused for n = 16). *)
op cache_ok (pk_seed : bytes) (c : W8.t Array96.t) : bool =
  cache256_ok pk_seed c.

end BaseSha2sT.
