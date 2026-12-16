from Jasmin require import JByte_array.

require import BArray32 BArray704.

clone SubByteArray as SBArray704_32  with theory Asmall <= BArray32,
                                          theory Abig <= BArray704.
