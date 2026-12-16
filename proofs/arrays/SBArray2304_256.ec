from Jasmin require import JByte_array.

require import BArray256 BArray2304.

clone SubByteArray as SBArray2304_256  with theory Asmall <= BArray256,
                                            theory Abig <= BArray2304.
