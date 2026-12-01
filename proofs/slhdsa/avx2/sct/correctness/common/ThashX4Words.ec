(*
 * The AVX2 instructions with which thash_x4 builds and reads the four-way
 * Keccak state, on 64-bit words and bytes, proved by circuit (bit-blasting)
 * with the instruction semantics bound in the FIPS 202 development.
 *
 * author: Dennis op 't Roodt 2026-11-30 (d.n.e.o.t.roodt@tue.nl)
 *)

require import AllCore List IntDiv.
from Jasmin require import JModel_x86.
require import Keccak_bindings.
require import SlhdsaShakeConstants.
require import Array8 Array12 WArray32 WArray48.
require import Bytes FIPS180_SHA2 AdrsBytes.

(* An index statement for all k < n becomes the conjunction of its n
   concrete instances (iota_), each of which circuit can check. *)

(* The byte swap of every 32-bit word (VPSHUFB with the BSWAP32 mask): byte
   b of the result is byte 3 - b mod 4 of the same 32-bit word. *)
lemma bswap32_byte (a : W256.t) (b : int) :
  0 <= b < 32 =>
  VPSHUFB_256 a thash_x4_n__THASH_X4_BSWAP32 \bits8 b = a \bits8 (4 * (b %/ 4) + 3 - b %% 4).
proof.
move=> hb.                                (* a byte position in the word *)
have : b \in iota_ 0 32 by smt(mem_iota). (* one of the 32 positions *)
move: {hb} b; apply/List.allP.            (* so: all 32 positions *)
rewrite -iotaredE /=.                     (* the 32 concrete instances *)
by circuit.                               (* checked bit by bit *)
qed.

(* VPERMQ with immediate 0 (0b00000000) puts 64-bit word 0 in every lane. *)
lemma vpermq0_lane (x : W256.t) (l : int) :
  0 <= l < 4 => VPERMQ x (W8.of_int 0) \bits64 l = x \bits64 0.
proof.
move=> hl.                               (* a lane *)
have : l \in iota_ 0 4 by smt(mem_iota). (* one of the 4 lanes *)
move: {hl} l; apply/List.allP.           (* so: all 4 lanes *)
rewrite -iotaredE /=.                    (* the 4 concrete instances *)
by circuit.                              (* checked bit by bit *)
qed.

(* VPERMQ with immediate 85 (0b01010101) puts 64-bit word 1 in every lane. *)
lemma vpermq1_lane (x : W256.t) (l : int) :
  0 <= l < 4 => VPERMQ x (W8.of_int 85) \bits64 l = x \bits64 1.
proof.
move=> hl.                               (* a lane *)
have : l \in iota_ 0 4 by smt(mem_iota). (* one of the 4 lanes *)
move: {hl} l; apply/List.allP.           (* so: all 4 lanes *)
rewrite -iotaredE /=.                    (* the 4 concrete instances *)
by circuit.                              (* checked bit by bit *)
qed.

(* VPERMQ with immediate 170 (0b10101010) puts 64-bit word 2 in every lane. *)
lemma vpermq2_lane (x : W256.t) (l : int) :
  0 <= l < 4 => VPERMQ x (W8.of_int 170) \bits64 l = x \bits64 2.
proof.
move=> hl.                               (* a lane *)
have : l \in iota_ 0 4 by smt(mem_iota). (* one of the 4 lanes *)
move: {hl} l; apply/List.allP.           (* so: all 4 lanes *)
rewrite -iotaredE /=.                    (* the 4 concrete instances *)
by circuit.                              (* checked bit by bit *)
qed.

(* The transpose of the input words: t0 and t1 into the low 128 bits,
   t2 and t3 into the high 128 bits, give t_l in lane l. *)
lemma transpose_lane (t0 t1 t2 t3 : W64.t) (l : int) :
  0 <= l < 4 =>
  VINSERTI128 (zeroextu256 (VPINSR_2u64 (VMOV_64 t0) t1 (W8.of_int 1)))
              (VPINSR_2u64 (VMOV_64 t2) t3 (W8.of_int 1)) (W8.of_int 1) \bits64 l
  = nth W64.zero [t0; t1; t2; t3] l.
proof.
move=> hl.                               (* a lane *)
have : l \in iota_ 0 4 by smt(mem_iota). (* one of the 4 lanes *)
move: {hl} l; apply/List.allP.           (* so: all 4 lanes *)
rewrite -iotaredE /=.                    (* the 4 concrete instances *)
by circuit.                              (* checked bit by bit *)
qed.

(* The padding word 0x1F: the byte 0x1F, then zeros, in every lane. *)
lemma pad1F_lane (l : int) :
  0 <= l < 4 => thash_x4_n__THASH_X4_PAD_1F \bits64 l = W64.of_int 31.
proof.
move=> hl.                               (* a lane *)
have : l \in iota_ 0 4 by smt(mem_iota). (* one of the 4 lanes *)
move: {hl} l; apply/List.allP.           (* so: all 4 lanes *)
rewrite -iotaredE /=.                    (* the 4 concrete instances *)
by circuit.                              (* checked bit by bit *)
qed.

(* The rate-bit word: zeros, then the byte 0x80 (2^63), in every lane. *)
lemma pad80_lane (l : int) :
  0 <= l < 4 => thash_x4_n__THASH_X4_PAD_80 \bits64 l = W64.of_int 9223372036854775808.
proof.
move=> hl.                               (* a lane *)
have : l \in iota_ 0 4 by smt(mem_iota). (* one of the 4 lanes *)
move: {hl} l; apply/List.allP.           (* so: all 4 lanes *)
rewrite -iotaredE /=.                    (* the 4 concrete instances *)
by circuit.                              (* checked bit by bit *)
qed.

(* The zero word is zero in every lane. *)
lemma zero_lane (l : int) :
  0 <= l < 4 => W256.zero \bits64 l = W64.zero.
proof.
move=> hl.                               (* a lane *)
have : l \in iota_ 0 4 by smt(mem_iota). (* one of the 4 lanes *)
move: {hl} l; apply/List.allP.           (* so: all 4 lanes *)
rewrite -iotaredE /=.                    (* the 4 concrete instances *)
by circuit.                              (* checked bit by bit *)
qed.


(* The bytes of the 0x1F padding word: 0x1F, then zeros. *)
lemma w64_1F_byte (b : int) :
  0 <= b < 8 => W64.of_int 31 \bits8 b = if b = 0 then W8.of_int 31 else W8.zero.
proof.
move=> hb.                               (* a byte position *)
have : b \in iota_ 0 8 by smt(mem_iota). (* one of the 8 positions *)
move: {hb} b; apply/List.allP.           (* so: all 8 positions *)
rewrite -iotaredE /=.                    (* the 8 concrete instances *)
by circuit.                              (* checked bit by bit *)
qed.

(* The bytes of the rate-bit word (2^63): zeros, then 0x80. *)
lemma w64_80_byte (b : int) :
  0 <= b < 8 => W64.of_int 9223372036854775808 \bits8 b = if b = 7 then W8.of_int 128 else W8.zero.
proof.
move=> hb.                               (* a byte position *)
have : b \in iota_ 0 8 by smt(mem_iota). (* one of the 8 positions *)
move: {hb} b; apply/List.allP.           (* so: all 8 positions *)
rewrite -iotaredE /=.                    (* the 8 concrete instances *)
by circuit.                              (* checked bit by bit *)
qed.

(* The bytes of the zero word are zero. *)
lemma w64_0_byte (b : int) :
  0 <= b < 8 => W64.zero \bits8 b = W8.zero.
proof.
move=> hb.                               (* a byte position *)
have : b \in iota_ 0 8 by smt(mem_iota). (* one of the 8 positions *)
move: {hb} b; apply/List.allP.           (* so: all 8 positions *)
rewrite -iotaredE /=.                    (* the 8 concrete instances *)
by circuit.                              (* checked bit by bit *)
qed.

(* The bytes of the padding word 0x9F (when the input ends at byte 128):
   0x1F, zeros, then 0x80. *)
lemma w64_9F_byte (b : int) :
  0 <= b < 8 => W64.of_int 9223372036854775839 \bits8 b
                = if b = 0 then W8.of_int 31 else if b = 7 then W8.of_int 128 else W8.zero.
proof.
move=> hb.                               (* a byte position *)
have : b \in iota_ 0 8 by smt(mem_iota). (* one of the 8 positions *)
move: {hb} b; apply/List.allP.           (* so: all 8 positions *)
rewrite -iotaredE /=.                    (* the 8 concrete instances *)
by circuit.                              (* checked bit by bit *)
qed.

(* The padding word 0x9F is 0x1F and the rate bit 0x80 in one word, in
   every lane. *)
lemma pad9F_lane (l : int) :
  0 <= l < 4 => thash_x4_n__THASH_X4_PAD_9F \bits64 l = W64.of_int 9223372036854775839.
proof.
move=> hl.                               (* a lane *)
have : l \in iota_ 0 4 by smt(mem_iota). (* one of the 4 lanes *)
move: {hl} l; apply/List.allP.           (* so: all 4 lanes *)
rewrite -iotaredE /=.                    (* the 4 concrete instances *)
by circuit.                              (* checked bit by bit *)
qed.

(* The key pair blend (KP = 1): the low half of every lane keeps y, the
   high half gets the byte-swapped 32-bit word l of x (the lane's key pair
   address). *)
lemma kp_blend_byte (y : W256.t) (x : W128.t) (l b : int) :
  0 <= l < 4 => 0 <= b < 8 =>
  (VPBLEND_8u32 y (VPSHUFB_256 (VPBROADCAST_2u128 x) thash_x4_n__THASH_X4_KP) (W8.of_int 170) \bits64 l) \bits8 b
  = if b < 4 then (y \bits64 l) \bits8 b else x \bits8 (4 * l + 7 - b).
proof.
move=> hl hb.                            (* a lane and a byte *)
have : b \in iota_ 0 8 by smt(mem_iota). (* one of the 8 bytes *)
move: {hb} b; apply/List.allP.           (* so: all 8 bytes ... *)
have : l \in iota_ 0 4 by smt(mem_iota). (* ... of one of the 4 lanes *)
move: {hl} l; apply/List.allP.           (* so: all 4 lanes *)
rewrite -!iotaredE /=.                   (* the 32 concrete instances *)
by circuit.                              (* checked bit by bit *)
qed.

(* An address (eight 32-bit words) read as one 256-bit word and byte
   swapped: byte i is byte 3 - i mod 4 of word i / 4, i.e. byte i of the
   big-endian address. *)
lemma bswap_read_byte (w : W32.t Array8.t) (i : int) :
  0 <= i < 32 =>
  VPSHUFB_256 (get256_direct (WArray32.init32 (fun k => w.[k])) 0) thash_x4_n__THASH_X4_BSWAP32 \bits8 i
  = w.[i %/ 4] \bits8 (3 - i %% 4).
proof.
move=> hi.                                                              (* a byte position *)
rewrite bswap32_byte //.                                                (* the swap: byte 4 (i / 4) + 3 - i mod 4 of the read *)
rewrite WArray32.get256E W32u8.pack32bE 1:/# W32u8.Pack.initiE 1:/# /=. (* the read is the 32 bytes of the array *)
rewrite /WArray32.init32 WArray32.initiE 1:/# /=.                       (* the bytes of the words, little-endian *)
have -> : (4 * (i %/ 4) + 3 - i %% 4) %/ 4 = i %/ 4 by smt().           (* still word i / 4 ... *)
by have -> : (4 * (i %/ 4) + 3 - i %% 4) %% 4 = 3 - i %% 4 by smt().    (* ... at byte 3 - i mod 4 *)
qed.

(* ------------------------------------------------------------------ *)
(* The address of each lane                                           *)

(* ADRS_l, the address of lane l: ADRS with its words 6 and 7 (chain and
   hash address, or tree height and tree index) replaced by the lane's
   pair w67[2l], w67[2l+1]. *)
op adrs_lane (a w67 : W32.t Array8.t) (l : int) : W32.t Array8.t =
  a.[6 <- w67.[2 * l]].[7 <- w67.[2 * l + 1]].

(* The shared address words (64-bit words j = 0, 1, 2: ADRS words 0 .. 5),
   byte swapped: byte b of word j is byte 8j + b of every lane's address. *)
lemma adrs_shared_byte (a w67 : W32.t Array8.t) (j l b : int) :
  0 <= j < 3 => 0 <= b < 8 =>
  (VPSHUFB_256 (get256_direct (WArray32.init32 (fun k => a.[k])) 0) thash_x4_n__THASH_X4_BSWAP32 \bits64 j) \bits8 b
  = nth W8.zero (adrs_bytes (adrs_lane a w67 l)) (8 * j + b).
proof.
move=> hj hb.                               (* a shared word and a byte position in it *)
rewrite W256_bits64_bits8 //.               (* byte 8j + b of the 256-bit word *)
rewrite bswap_read_byte 1:/#.               (* is byte 3 - b mod 4 of ADRS word (8j + b) / 4 *)
rewrite nth_adrs_bytes 1:/#.                (* and so is byte 8j + b of the lane's address ... *)
rewrite /adrs_lane !Array8.get_setE 1,2:/#. (* ... whose words below 6 are those of ADRS *)
by rewrite !ifF 1,2:/#.                     (* word (8j + b) / 4 is below 6 *)
qed.

(* The per-lane address words (ADRS words 6 and 7 of lane l, from w67),
   byte swapped: byte b of 64-bit word l is byte 24 + b of lane l's
   address. *)
lemma adrs_lane_byte (a w67 : W32.t Array8.t) (l b : int) :
  0 <= l < 4 => 0 <= b < 8 =>
  (VPSHUFB_256 (get256_direct (WArray32.init32 (fun k => w67.[k])) 0) thash_x4_n__THASH_X4_BSWAP32 \bits64 l) \bits8 b
  = nth W8.zero (adrs_bytes (adrs_lane a w67 l)) (24 + b).
proof.
move=> hl hb.                               (* a lane and a byte position *)
rewrite W256_bits64_bits8 //.               (* byte 8l + b of the 256-bit word *)
rewrite bswap_read_byte 1:/#.               (* is byte 3 - b mod 4 of w67 word 2l + b / 4 *)
rewrite nth_adrs_bytes 1:/#.                (* and byte 24 + b of the lane's address is ... *)
rewrite /adrs_lane !Array8.get_setE 1,2:/#. (* ... byte 3 - b mod 4 of its word 6 or 7 *)
case: (b < 4) => hb4.                       (* word 6 or word 7? *)
+ by rewrite ifF 1:/# ifT /#.               (* word 6: w67[2l] *)
by rewrite ifT /#.                          (* word 7: w67[2l + 1] *)
qed.

(* ------------------------------------------------------------------ *)
(* The address of each lane, with per-lane key pair addresses (KP = 1) *)

(* The 12-word w67 of KP = 1 (pairs w67[2l], w67[2l+1] and the key pair
   addresses w67[8 .. 11]), read as one 256-bit word and byte swapped:
   byte i is byte 3 - i mod 4 of word i / 4. *)
lemma bswap_read_byte12 (w : W32.t Array12.t) (i : int) :
  0 <= i < 32 =>
  VPSHUFB_256 (get256_direct (WArray48.init32 (fun k => w.[k])) 0) thash_x4_n__THASH_X4_BSWAP32 \bits8 i
  = w.[i %/ 4] \bits8 (3 - i %% 4).
proof.
move=> hi.                                                              (* a byte position *)
rewrite bswap32_byte //.                                                (* the swap: byte 4 (i / 4) + 3 - i mod 4 of the read *)
rewrite WArray48.get256E W32u8.pack32bE 1:/# W32u8.Pack.initiE 1:/# /=. (* the read is the first 32 bytes of the array *)
rewrite /WArray48.init32 WArray48.initiE 1:/# /=.                       (* the bytes of the words, little-endian *)
have -> : (4 * (i %/ 4) + 3 - i %% 4) %/ 4 = i %/ 4 by smt().           (* still word i / 4 ... *)
by have -> : (4 * (i %/ 4) + 3 - i %% 4) %% 4 = 3 - i %% 4 by smt().    (* ... at byte 3 - i mod 4 *)
qed.

(* The 128-bit read of the key pair addresses w67[8 .. 11]: byte j is byte
   j mod 4 of w67[8 + j / 4]. *)
lemma kp_read_byte (w : W32.t Array12.t) (j : int) :
  0 <= j < 16 =>
  get128_direct (WArray48.init32 (fun k => w.[k])) 32 \bits8 j = w.[8 + j %/ 4] \bits8 (j %% 4).
proof.
move=> hj.                                                              (* a byte position *)
rewrite WArray48.get128E W16u8.pack16bE 1:/# W16u8.Pack.initiE 1:/# /=. (* byte 32 + j of the array *)
rewrite /WArray48.init32 WArray48.initiE 1:/# /=.                       (* the bytes of the words, little-endian *)
have -> : (32 + j) %/ 4 = 8 + j %/ 4 by smt().                          (* word 8 + j / 4 ... *)
by have -> : (32 + j) %% 4 = j %% 4 by smt().                           (* ... at byte j mod 4 *)
qed.

(* ADRS_l with KP = 1: ADRS with its word 5 (key pair address) replaced by
   w67[8 + l] and its words 6 and 7 by w67[2l], w67[2l + 1]. *)
op adrs_lane_kp (a : W32.t Array8.t) (w67 : W32.t Array12.t) (l : int) : W32.t Array8.t =
  a.[5 <- w67.[8 + l]].[6 <- w67.[2 * l]].[7 <- w67.[2 * l + 1]].

(* The shared address words 0 and 1 (ADRS words 0 .. 3), byte swapped:
   byte b of word j is byte 8j + b of every lane's address. *)
lemma adrs_shared_byte_kp (a : W32.t Array8.t) (w67 : W32.t Array12.t) (j l b : int) :
  0 <= j < 2 => 0 <= b < 8 =>
  (VPSHUFB_256 (get256_direct (WArray32.init32 (fun k => a.[k])) 0) thash_x4_n__THASH_X4_BSWAP32 \bits64 j) \bits8 b
  = nth W8.zero (adrs_bytes (adrs_lane_kp a w67 l)) (8 * j + b).
proof.
move=> hj hb.                                   (* a shared word and a byte position in it *)
rewrite W256_bits64_bits8 //.                   (* byte 8j + b of the 256-bit word *)
rewrite bswap_read_byte 1:/#.                   (* is byte 3 - b mod 4 of ADRS word (8j + b) / 4 *)
rewrite nth_adrs_bytes 1:/#.                    (* and so is byte 8j + b of the lane's address ... *)
rewrite /adrs_lane_kp !Array8.get_setE 1..3:/#. (* ... whose words below 5 are those of ADRS *)
by rewrite !ifF 1..3:/#.                        (* word (8j + b) / 4 is below 4 *)
qed.

(* The blended address word 2 (KP = 1): ADRS word 4, shared, and the
   lane's key pair address w67[8 + l] as word 5: byte b of lane l is byte
   16 + b of lane l's address. *)
lemma adrs_kp_byte (a : W32.t Array8.t) (w67 : W32.t Array12.t) (l b : int) :
  0 <= l < 4 => 0 <= b < 8 =>
  (VPBLEND_8u32
     (VPERMQ (VPSHUFB_256 (get256_direct (WArray32.init32 (fun k => a.[k])) 0) thash_x4_n__THASH_X4_BSWAP32) (W8.of_int 170))
     (VPSHUFB_256 (VPBROADCAST_2u128 (get128_direct (WArray48.init32 (fun k => w67.[k])) 32)) thash_x4_n__THASH_X4_KP)
     (W8.of_int 170) \bits64 l) \bits8 b
  = nth W8.zero (adrs_bytes (adrs_lane_kp a w67 l)) (16 + b).
proof.
move=> hl hb.                                                        (* a lane and a byte position *)
rewrite kp_blend_byte //.                                            (* the low half from ADRS, the high half from w67 *)
rewrite nth_adrs_bytes 1:/#.                                         (* byte 16 + b of the lane's address: word 4 or 5 *)
rewrite /adrs_lane_kp !Array8.get_setE 1..3:/#.                      (* its words 4 and 5 *)
case: (b < 4) => hb4.                                                (* ADRS word 4, or the key pair address? *)
+ rewrite vpermq2_lane // W256_bits64_bits8 // bswap_read_byte 1:/#. (* byte 16 + b of the swapped ADRS ... *)
  by rewrite !ifF 1..3:/#; congr; smt().                             (* ... is byte 3 - b of ADRS word 4 *)
rewrite kp_read_byte 1:/#.                                           (* byte 4l + 7 - b of the key pair addresses *)
rewrite ifF 1:/# ifF 1:/# ifT 1:/#.                                  (* word 5 of the lane's address is w67[8 + l] *)
congr; smt().                                                        (* at byte 7 - b *)
qed.

(* The per-lane address words 6 and 7 (KP = 1, from the 12-word w67), byte
   swapped: byte b of 64-bit word l is byte 24 + b of lane l's address. *)
lemma adrs_lane_byte_kp (a : W32.t Array8.t) (w67 : W32.t Array12.t) (l b : int) :
  0 <= l < 4 => 0 <= b < 8 =>
  (VPSHUFB_256 (get256_direct (WArray48.init32 (fun k => w67.[k])) 0) thash_x4_n__THASH_X4_BSWAP32 \bits64 l) \bits8 b
  = nth W8.zero (adrs_bytes (adrs_lane_kp a w67 l)) (24 + b).
proof.
move=> hl hb.                                   (* a lane and a byte position *)
rewrite W256_bits64_bits8 //.                   (* byte 8l + b of the 256-bit word *)
rewrite bswap_read_byte12 1:/#.                 (* is byte 3 - b mod 4 of w67 word 2l + b / 4 *)
rewrite nth_adrs_bytes 1:/#.                    (* and byte 24 + b of the lane's address is ... *)
rewrite /adrs_lane_kp !Array8.get_setE 1..3:/#. (* ... byte 3 - b mod 4 of its word 6 or 7 *)
case: (b < 4) => hb4.                           (* word 6 or word 7? *)
+ by rewrite ifF 1:/# ifT /#.                   (* word 6: w67[2l] *)
by rewrite ifT /#.                              (* word 7: w67[2l + 1] *)
qed.

(* ------------------------------------------------------------------ *)
(* Bytes of 64-bit words                                              *)

(* Byte b of a xor is the xor of the bytes b. *)
lemma xor_bits8 (x y : W64.t) (b : int) :
  0 <= b < 8 => (x `^` y) \bits8 b = (x \bits8 b) `^` (y \bits8 b).
proof.
move=> hb.                               (* a byte position *)
have : b \in iota_ 0 8 by smt(mem_iota). (* one of the 8 positions *)
move: {hb} b; apply/List.allP.           (* so: all 8 positions *)
rewrite -iotaredE /=.                    (* the 8 concrete instances *)
by circuit.                              (* checked bit by bit *)
qed.
