from Jasmin require import JByte_array.

require import BArray32 BArray160.

clone SubByteArray as SBArray160_32  with theory Asmall <= BArray32,
                                          theory Abig <= BArray160.
