from Jasmin require import JByte_array.

require import BArray16 BArray256.

clone SubByteArray as SBArray256_16  with theory Asmall <= BArray16,
                                          theory Abig <= BArray256.
