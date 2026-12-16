from Jasmin require import JByte_array.

require import BArray64 BArray2032.

clone SubByteArray as SBArray2032_64  with theory Asmall <= BArray64,
                                           theory Abig <= BArray2032.
