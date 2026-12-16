from Jasmin require import JByte_array.

require import BArray32 BArray96.

clone SubByteArray as SBArray96_32  with theory Asmall <= BArray32,
                                         theory Abig <= BArray96.
