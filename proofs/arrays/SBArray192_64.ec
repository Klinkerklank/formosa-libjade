from Jasmin require import JByte_array.

require import BArray64 BArray192.

clone SubByteArray as SBArray192_64  with theory Asmall <= BArray64,
                                          theory Abig <= BArray192.
