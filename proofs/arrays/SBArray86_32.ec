from Jasmin require import JByte_array.

require import BArray32 BArray86.

clone SubByteArray as SBArray86_32  with theory Asmall <= BArray32,
                                         theory Abig <= BArray86.
