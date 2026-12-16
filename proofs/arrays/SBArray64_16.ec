from Jasmin require import JByte_array.

require import BArray16 BArray64.

clone SubByteArray as SBArray64_16  with theory Asmall <= BArray16,
                                         theory Abig <= BArray64.
