from Jasmin require import JByte_array.

require import BArray16 BArray128.

clone SubByteArray as SBArray128_16  with theory Asmall <= BArray16,
                                          theory Abig <= BArray128.
