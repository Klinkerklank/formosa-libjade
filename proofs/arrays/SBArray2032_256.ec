from Jasmin require import JByte_array.

require import BArray256 BArray2032.

clone SubByteArray as SBArray2032_256  with theory Asmall <= BArray256,
                                            theory Abig <= BArray2032.
