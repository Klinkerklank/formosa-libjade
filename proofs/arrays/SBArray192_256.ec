from Jasmin require import JByte_array.

require import BArray256 BArray192.

clone SubByteArray as SBArray192_256  with theory Asmall <= BArray256,
                                           theory Abig <= BArray192.
