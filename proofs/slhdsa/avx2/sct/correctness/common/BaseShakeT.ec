require import AllCore.
from Jasmin require import JWord.
require import Array96.
require import Bytes SlhdsaRepr.
require SlhdsaShakeT.

(* The parameter of every generic proof theory of the implementation for
   the SHAKE parameter sets (SLH-DSA-SHAKE-128s/f, -192s/f, -256s/f): the
   generic model R of the family, whose parameter set R.p is any of the
   family's rows of FIPS 205 Table 2 (R.p_family). The specification takes
   the parameter set as an argument, so the lemmas apply it to R.p. A
   parameter set instantiates this theory with its instance Slhdsa<set>I. *)
abstract theory BaseShakeT.

clone import SlhdsaShakeT.SlhdsaShakeT as R.

end BaseShakeT.
