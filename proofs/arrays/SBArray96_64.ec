from Jasmin require import JByte_array.

require import BArray64 BArray96.

clone SubByteArray as SBArray96_64  with theory Asmall <= BArray64,
                                         theory Abig <= BArray96.
