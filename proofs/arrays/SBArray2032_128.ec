from Jasmin require import JByte_array.

require import BArray128 BArray2032.

clone SubByteArray as SBArray2032_128  with theory Asmall <= BArray128,
                                            theory Abig <= BArray2032.
