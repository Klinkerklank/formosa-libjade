from Jasmin require import JByte_array.

require import BArray32 BArray256.

clone SubByteArray as SBArray256_32  with theory Asmall <= BArray32,
                                          theory Abig <= BArray256.
