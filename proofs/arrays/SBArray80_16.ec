from Jasmin require import JByte_array.

require import BArray16 BArray80.

clone SubByteArray as SBArray80_16  with theory Asmall <= BArray16,
                                         theory Abig <= BArray80.
