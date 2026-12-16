from Jasmin require import JByte_array.

require import BArray16 BArray32.

clone SubByteArray as SBArray32_16  with theory Asmall <= BArray16,
                                         theory Abig <= BArray32.
