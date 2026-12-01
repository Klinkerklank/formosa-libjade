(*
 * Correctness of the four-way SHAKE256 hash functions of the SHAKE
 * parameter sets (thash_x4: four F or H at once, t_len_x4: four T_len at
 * once) against FIPS205_Hash, over the generic model SlhdsaShakeT.
 *
 * author: Dennis op 't Roodt 2026-11-30 (d.n.e.o.t.roodt@tue.nl)
 *)

require import AllCore List IntDiv.
from Jasmin require import JModel_x86.
require import Array4 Array7 Array8 Array12 Array25 Array32 WArray32 WArray48 WArray200 WArray800.
from CryptoSpecs require import FIPS202_SHA3_Spec Keccak1600_Spec.
from Keccak require import Keccak1600_ref Keccak1600_avx2.
require import Keccak1600_statebytes.
from Keccak require import Keccak1600_avx2x4.
require import JWordList.
require import Bytes FIPS202_Bytes FIPS205_Params FIPS205_Address FIPS205_Hash FIPS205_External.
require import AdrsBytes ThashX4Words SlhdsaShakeConstants.
require SlhdsaShakeT HashShakeT.

abstract theory HashX4ShakeT.

clone import SlhdsaShakeT.SlhdsaShakeT as R.

(* The single-lane hash proofs: the facts about the parameters, the
   one-block absorption and the transferred Keccak lemmas. *)
clone import HashShakeT.HashShakeT as HS with theory R <- R.
import KS.

import Array_spx_n WArray_spx_n.

(* ------------------------------------------------------------------ *)
(* Four tweakable hashes at once: thash_x4                            *)

(* thash_x4 computes out_l = SHAKE256(PK.seed || ADRS_l || M_l, 8n) for
   the four lanes l = 0..3 on the four-way Keccak state, in which word k
   of lane l is the 64-bit part l of the 256-bit word k. Each input fits
   one block, so the code builds the padded block directly, permutes once
   and copies the first n bytes of every lane. There are three variants:
   M of n bytes (thash_x4_n), with per-lane key pair addresses
   (thash_x4_n_kp), and M of 2n bytes (thash_x4_2n). *)

(* An input shorter than 135 bytes is absorbed in one block: the SHAKE
   padding (0x1F after it, the rate bit at byte 135) on the zero state,
   with no permutation yet. *)
lemma absorb_one_block (L : W8.t list) :
  size L < 135 =>
  ABSORB1600 (W8.of_int 31) 136 L = addratebit 136 (bytes2state (rcons L (W8.of_int 31))).
proof.
move=> hL.                                                         (* one block *)
have hs := size_ge0 L.                                             (* a length is nonnegative *)
rewrite /ABSORB1600 /stateabsorb_last /stateabsorb.                (* the FIPS 202 absorption, unfolded *)
rewrite (chunkremains_small 136 L) 1:/#.                           (* all of L remains for the last block *)
rewrite (chunk_take_eq 136 L) // divz_small 1:/# /= take0.         (* and no whole block comes before it *)
rewrite BitEncoding.BitChunking.chunk_nil /stateabsorb_iblocks /=. (* nothing absorbed and permuted: the zero state *)
by rewrite addstate_st0.                                           (* the zero state plus the padded block is the block *)
qed.

(* Byte i of the padded one-block input X: X itself, the 0x1F right after
   it, the rate bit 0x80 at byte 135, zeros elsewhere. *)
op blockbyte (X : W8.t list) (i : int) : W8.t =
  if i < size X then nth W8.zero X i
  else if i = size X then W8.of_int 31
  else if i = 135 then W8.of_int 128
  else W8.zero.

(* Byte b of word k of the absorbed one-block state is byte 8k + b of the
   padded block. *)
lemma block_byte (X : W8.t list) (k b : int) :
  size X < 135 => 0 <= k < 25 => 0 <= b < 8 =>
  (ABSORB1600 (W8.of_int 31) 136 X).[k] \bits8 b = blockbyte X (8 * k + b).
proof.
move=> hX hk hb.                                               (* one block, a word and a byte in it *)
rewrite absorb_one_block // /addratebit /addratebit8.          (* the padded block with the rate bit *)
rewrite Array25.initiE //=.                                    (* word k of the state, as bytes ... *)
rewrite WArray200.get64E W8u8.pack8bE // W8u8.Pack.initiE //=. (* ... byte b of it is byte 8k + b *)
rewrite -bytes2stbytesP stwordsK.                              (* the bytes of the block *)
rewrite WArray200.get_setE 1:/#.                               (* the rate bit at byte 135, or not *)
rewrite !WArray200.get_of_list 1,2:/#.                         (* bytes of the list X ++ [0x1F] *)
rewrite !nth_rcons /blockbyte.                                 (* X, then 0x1F, then zeros *)
case: (8 * k + b = 135) => h.                                  (* byte 135? *)
+ smt(W8.xor0w).                                               (* zero xor 0x80 *)
smt().                                                         (* any other byte: the same *)
qed.

(* The four n-byte messages are an Array_sk_bytes: read it with .[_]. *)
import Array_sk_bytes.

(* M_l, the message of lane l: n bytes of the input from offset l n. *)
op x4_in (inp : W8.t Array_sk_bytes.t) (l : int) : W8.t list =
  mkseq (fun i => inp.[l * spx_n + i]) spx_n.

(* The input lane l hashes: PK.seed || ADRS_l || M_l. *)
op x4_input (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (l : int) : W8.t list =
  Array_spx_n.to_list pk ++ adrs_bytes (adrs_lane a w67 l) ++ x4_in inp l.

(* The input of a lane has 2n + 32 bytes. *)
lemma size_x4_input (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (l : int) :
  size (x4_input pk a w67 inp l) = 2 * spx_n + 32.
proof.
rewrite /x4_input /x4_in !size_cat Array_spx_n.size_to_list size_adrs_bytes size_mkseq. (* n, 32 and n bytes *)
smt(ge0_spx_n).                                                                         (* max 0 n = n *)
qed.

(* Byte i of the padded block of lane l: PK.seed, ADRS_l, M_l, then the
   padding. *)
lemma blockbyte_x4 (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (l i : int) :
  0 <= i =>
  blockbyte (x4_input pk a w67 inp l) i
  = if i < spx_n then pk.[i]
    else if i < spx_n + 32 then nth W8.zero (adrs_bytes (adrs_lane a w67 l)) (i - spx_n)
    else if i < 2 * spx_n + 32 then inp.[l * spx_n + (i - spx_n - 32)]
    else if i = 2 * spx_n + 32 then W8.of_int 31
    else if i = 135 then W8.of_int 128
    else W8.zero.
proof.
move=> hi.                                                   (* a byte position *)
have hn := spx_n_bounds.                                     (* n is 16, 24 or 32 *)
rewrite /blockbyte size_x4_input /x4_input -!catA.           (* PK.seed ++ (ADRS_l ++ M_l), then the padding *)
case: (i < 2 * spx_n + 32) => h3.                            (* in the input, or in the padding? *)
- rewrite !nth_cat Array_spx_n.size_to_list size_adrs_bytes. (* in PK.seed, ADRS_l or M_l? *)
  have -> : max 0 spx_n = spx_n by smt().                    (* PK.seed has n bytes *)
  case: (i < spx_n) => h1.                                   (* in PK.seed, or after it? *)
  + by rewrite nth_to_list_n /#.                             (* in PK.seed *)
  case: (i - spx_n < 32) => h2.                              (* in ADRS_l, or after it? *)
  + smt().                                                   (* in ADRS_l *)
  rewrite /x4_in nth_mkseq 1:/# /=.                          (* in M_l *)
  smt().                                                     (* the same byte of the input *)
smt().                                                       (* in the padding: the same on both sides *)
qed.

(* The block lane l absorbs, before the permutation: PK.seed || ADRS_l ||
   M_l with the SHAKE padding. *)
op x4_block (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (l : int) : W64.t Array25.t =
  ABSORB1600 (W8.of_int 31) 136 (x4_input pk a w67 inp l).

(* n is a multiple of 8: the state words of PK.seed and M_l are whole. *)
lemma spx_n_div8 : spx_n %/ 8 * 8 = spx_n.
proof.
by case: spx_n_cases => [->|[->|->]]. (* 16, 24 and 32 *)
qed.

(* Byte b of word k of the block of lane l is byte 8k + b of its padded
   input. *)
lemma x4_block_byte (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (l k b : int) :
  0 <= k < 25 => 0 <= b < 8 =>
  (x4_block pk a w67 inp l).[k] \bits8 b = blockbyte (x4_input pk a w67 inp l) (8 * k + b).
proof.
move=> hk hb.                    (* a word and a byte in it *)
rewrite /x4_block block_byte //. (* one block *)
rewrite size_x4_input.           (* of 2n + 32 bytes ... *)
smt(spx_n_bounds).               (* ... which is below 135 *)
qed.

(* Lane l of the PK.seed word k (k < n/8): broadcast, it is word k of the
   block. *)
lemma x4_word_pk (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (k l : int) :
  0 <= k < spx_n %/ 8 => 0 <= l < 4 =>
  VPBROADCAST_4u64 (get64_direct (WArray_spx_n.init8 (fun i => pk.[i])) (8 * k)) \bits64 l
  = (x4_block pk a w67 inp l).[k].
proof.
move=> hk hl.                                                     (* a word of PK.seed and a lane *)
have hn := spx_n_bounds.                                          (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                            (* n is a multiple of 8 *)
rewrite VPBROADCAST_4u64_bits64 //.                               (* every lane holds the word *)
apply W8u8.wordP => b hb.                                         (* compare byte by byte: byte b *)
rewrite x4_block_byte 1:/# // blockbyte_x4 1:/#.                  (* byte 8k + b of the block ... *)
rewrite ifT 1:/#.                                                 (* ... is in PK.seed *)
rewrite WArray_spx_n.get64E W8u8.pack8bE // W8u8.Pack.initiE //=. (* byte 8k + b of the read ... *)
by rewrite /WArray_spx_n.init8 WArray_spx_n.initiE 1:/#.          (* ... is byte 8k + b of PK.seed *)
qed.

(* The shared ADRS word j (j < 3, ADRS words 2j, 2j + 1), byte swapped:
   it is word n/8 + j of the block of every lane. *)
lemma x4_word_adrs (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (j l : int) :
  0 <= j < 3 => 0 <= l < 4 =>
  VPSHUFB_256 (get256_direct (WArray32.init32 (fun i => a.[i])) 0) thash_x4_n__THASH_X4_BSWAP32 \bits64 j
  = (x4_block pk a w67 inp l).[spx_n %/ 8 + j].
proof.
move=> hj hl.                                    (* a shared ADRS word and a lane *)
have hn := spx_n_bounds.                         (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                           (* n is a multiple of 8 *)
apply W8u8.wordP => b hb.                        (* compare byte by byte: byte b *)
rewrite (adrs_shared_byte a w67 j l b) //.       (* byte 8j + b of ADRS_l *)
rewrite x4_block_byte 1:/# // blockbyte_x4 1:/#. (* byte n + 8j + b of the block ... *)
rewrite ifF 1:/# ifT 1:/#.                       (* ... is in ADRS_l *)
congr.                                           (* at the same position *)
smt().                                           (* n + 8j + b - n = 8j + b *)
qed.

(* The per-lane ADRS word (ADRS words 6 and 7 of each lane, from w67),
   byte swapped: lane l of it is word n/8 + 3 of the block of lane l. *)
lemma x4_word_w67 (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (l : int) :
  0 <= l < 4 =>
  VPSHUFB_256 (get256_direct (WArray32.init32 (fun i => w67.[i])) 0) thash_x4_n__THASH_X4_BSWAP32 \bits64 l
  = (x4_block pk a w67 inp l).[spx_n %/ 8 + 3].
proof.
move=> hl.                                       (* a lane *)
have hn := spx_n_bounds.                         (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                           (* n is a multiple of 8 *)
apply W8u8.wordP => b hb.                        (* compare byte by byte: byte b *)
rewrite (adrs_lane_byte a w67 l b) //.           (* byte 24 + b of ADRS_l *)
rewrite x4_block_byte 1:/# // blockbyte_x4 1:/#. (* byte n + 24 + b of the block ... *)
rewrite ifF 1:/# ifT 1:/#.                       (* ... is in ADRS_l *)
congr.                                           (* at the same position *)
smt().                                           (* n + 24 + b - n = 24 + b *)
qed.

(* Word k of M_l (k < n/8), read from the input at l n + 8k: it is word
   n/8 + 4 + k of the block of lane l. *)
lemma x4_word_in (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (k l : int) :
  0 <= k < spx_n %/ 8 => 0 <= l < 4 =>
  WArray_sk_bytes.get64_direct (WArray_sk_bytes.init8 (fun i => inp.[i])) (l * spx_n + 8 * k)
  = (x4_block pk a w67 inp l).[spx_n %/ 8 + 4 + k].
proof.
move=> hk hl.                                                        (* a word of M_l and a lane *)
have hn := spx_n_bounds.                                             (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                               (* n is a multiple of 8 *)
apply W8u8.wordP => b hb.                                            (* compare byte by byte: byte b *)
rewrite x4_block_byte 1:/# // blockbyte_x4 1:/#.                     (* byte n + 32 + 8k + b of the block ... *)
rewrite ifF 1:/# ifF 1:/# ifT 1:/#.                                  (* ... is in M_l *)
rewrite WArray_sk_bytes.get64E W8u8.pack8bE // W8u8.Pack.initiE //=. (* byte b of the read ... *)
rewrite /WArray_sk_bytes.init8 WArray_sk_bytes.initiE 1:/# /=.       (* ... is an input byte *)
congr.                                                               (* at the same position *)
smt().                                                               (* l n + 8k + b *)
qed.

(* The padding word (2n + 32)/8 of every lane is 0x1F. *)
lemma x4_word_pad (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (l : int) :
  (x4_block pk a w67 inp l).[(spx_n + 32 + spx_n) %/ 8] = W64.of_int 31.
proof.
have hn := spx_n_bounds.                                                      (* n is 16, 24 or 32 *)
have hp : (spx_n + 32 + spx_n) %/ 8 * 8 = 2 * spx_n + 32 by smt(spx_n_cases). (* the input ends at a word boundary *)
apply W8u8.wordP => b hb.                                                     (* compare byte by byte: byte b *)
rewrite x4_block_byte 1:/# // blockbyte_x4 1:/#.                              (* byte 2n + 32 + b of the block *)
rewrite w64_1F_byte //.                                                       (* 0x1F, then zeros *)
case: (b = 0) => hb0.                                                         (* the first byte? *)
+ smt().                                                                      (* byte 0: the 0x1F right after the input *)
smt().                                                                        (* then zeros *)
qed.

(* Word 16 of every lane holds the rate bit: 0x80 in its last byte. *)
lemma x4_word_rate (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (l : int) :
  (x4_block pk a w67 inp l).[16] = W64.of_int 9223372036854775808.
proof.
have hn := spx_n_bounds.                    (* n is 16, 24 or 32 *)
apply W8u8.wordP => b hb.                   (* compare byte by byte: byte b *)
rewrite x4_block_byte // blockbyte_x4 1:/#. (* byte 128 + b of the block *)
rewrite w64_80_byte //.                     (* zeros, then 0x80 *)
case: (b = 7) => hb7.                       (* the last byte? *)
+ by rewrite hb7 /= !ifF /#.                (* byte 135: the rate bit *)
by rewrite !ifF /#.                         (* zeros *)
qed.

(* The other words, after the padding word and apart from word 16, are
   zero. *)
lemma x4_word_zero (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (k l : int) :
  (spx_n + 32 + spx_n) %/ 8 < k < 25 => k <> 16 =>
  (x4_block pk a w67 inp l).[k] = W64.zero.
proof.
move=> hk h16.                                                                (* a word after the padding word, not word 16 *)
have hn := spx_n_bounds.                                                      (* n is 16, 24 or 32 *)
have hp : (spx_n + 32 + spx_n) %/ 8 * 8 = 2 * spx_n + 32 by smt(spx_n_cases). (* the input ends at a word boundary *)
apply W8u8.wordP => b hb.                                                     (* compare byte by byte: byte b *)
rewrite x4_block_byte 1:/# // blockbyte_x4 1:/#.                              (* byte 8k + b of the block *)
rewrite w64_0_byte //.                                                        (* zeros *)
by rewrite !ifF /#.                                                           (* past the input and the 0x1F, not byte 135 *)
qed.

(* Here we prove that thash_x4_n____thash_x4 (M of n bytes) always terminates. *)
lemma thash_x4_n____thash_x4_ll : islossless M.thash_x4_n____thash_x4.
proof.
proc.                        (* replace the procedure by its body *)
while (true) (4 - l).        (* the output: l counts up to 4 lanes *)
+ move=> z.                  (* the variant before the step *)
  wp.                        (* the lane counter *)
  while (true) (inc - k).    (* the n/8 words of lane l *)
  + move=> z'.               (* the variant before the step *)
    by auto; smt().          (* one more word, closer to n/8 *)
  by auto; smt().            (* the inner loop stops; one more lane *)
wp.                          (* l <- 0 *)
call _keccakf1600_avx2x4_ll. (* the four-way permutation terminates *)
while (true) (25 - k).       (* zeros in the rest of the state: k counts up to 25 *)
+ move=> z.                  (* the variant before the step *)
  by auto; smt().            (* one more word, closer to 25 *)
wp.                          (* the padding *)
while (true) (inc - k).      (* M: k counts up to its number of words *)
+ move=> z.                  (* the variant before the step *)
  by auto; smt().            (* one more word *)
wp.                          (* ADRS *)
while (true) (inc - k).      (* PK.seed: k counts up to n/8 *)
+ move=> z.                  (* the variant before the step *)
  by auto; smt().            (* one more word, closer to n/8 *)
by auto; smt().              (* every loop stops *)
qed.

(* The four-way state holds the blocks of the four lanes in its words
   0 .. K-1: lane l of word k is word k of the block of lane l. *)
op x4_built (st : W256.t Array25.t) (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t)
            (inp : W8.t Array_sk_bytes.t) (K : int) : bool =
  forall k, 0 <= k < K => forall l, 0 <= l < 4 => st.[k] \bits64 l = (x4_block pk a w67 inp l).[k].

(* A 64-bit store into out at byte offset o0, read back as bytes: bytes
   o0 .. o0 + 7 are the word, little-endian; the others are unchanged. *)
lemma out_store (o : W8.t Array_sk_bytes.t) (o0 : int) (t : W64.t) (j : int) :
  0 <= o0 => o0 + 8 <= 4 * spx_n => 0 <= j < 4 * spx_n =>
  (Array_sk_bytes.init (WArray_sk_bytes.get8 (WArray_sk_bytes.set64_direct (WArray_sk_bytes.init8 (fun i => o.[i])) o0 t))).[j]
  = if o0 <= j < o0 + 8 then t \bits8 (j - o0) else o.[j].
proof.
move=> ho hs hj.                                                                     (* a store inside out, a byte of out *)
have hsz : sk_bytes = 4 * spx_n by rewrite /sk_bytes.                                (* out has 4n bytes *)
rewrite Array_sk_bytes.initiE 1:/# /=.                                               (* byte j of the result *)
rewrite WArray_sk_bytes.get8_set64_directE //.                                       (* inside the stored word, or not *)
case: (o0 <= j < o0 + 8) => // _.                                                    (* outside: *)
by rewrite /WArray_sk_bytes.get8 /WArray_sk_bytes.init8 WArray_sk_bytes.initiE 1:/#. (* the old byte *)
qed.

(* The code reads 64-bit word 4k + l of the four-way state: that is lane l
   of word k. *)
lemma x4_read_lane (st : W256.t Array25.t) (k l : int) :
  0 <= k < 25 => 0 <= l < 4 =>
  get64_direct (WArray800.init256 (fun i => st.[i])) (8 * (4 * k + l)) = st.[k] \bits64 l.
proof.
move=> hk hl.                                (* a word and a lane *)
rewrite (get64_init256 st (4 * k + l)) 1:/#. (* word (4k + l) / 4, lane (4k + l) mod 4 ... *)
by congr; [congr | ]; smt().                 (* ... is word k, lane l *)
qed.

(* Byte i of a squeeze of n bytes (one block) is byte i mod 8 of word i / 8
   of the permuted state. *)
lemma squeeze_byte_n (A : W64.t Array25.t) (i : int) :
  0 <= i < spx_n =>
  nth W8.zero (SQUEEZE1600 136 spx_n A) i = (keccak_f1600_op A).[i %/ 8] \bits8 (i %% 8).
proof.
move=> hi.                                                          (* a byte of the output *)
have hn := spx_n_bounds.                                            (* n <= 32: one block *)
rewrite (squeeze_byte A spx_n i) 1,2:/#.                            (* byte i of the permuted state *)
by rewrite /WArray200.get8 /WArray200.init64 WArray200.initiE 1:/#. (* as byte i mod 8 of word i / 8 *)
qed.

(* Here we prove that if thash_x4_n____thash_x4 terminates, its output is
   correct: lane l of out is F of FIPS 205 on PK.seed, ADRS_l and M_l. *)
lemma thash_x4_n____thash_x4_correct (_in : W8.t Array_sk_bytes.t) (_pk : W8.t Array_spx_n.t) (_a _w : W32.t Array8.t) :
  hoare [M.thash_x4_n____thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = F p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane _a _w l)) (x4_in _in l)].
proof.
proc.                                                                                                                                                                                                                                                                                                                                       (* replace the procedure by its body *)
have hn := spx_n_bounds.                                                                                                                                                                                                                                                                                                                    (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                                                                                                                                                                                                                                                                                                      (* n is a multiple of 8 *)
seq 4 : (#pre /\ x4_built st pkseed adrs w67 in_0 (spx_n %/ 8)).                                                                                                                                                                                                                                                                            (* after the PK.seed loop: words 0 .. n/8 - 1 built *)
+ while (#pre /\ inc = spx_n %/ 8 /\ 0 <= k <= inc /\ x4_built st pkseed adrs w67 in_0 k).                                                                                                                                                                                                                                                  (* invariant: words 0 .. k - 1 built *)
  + auto => &hr [[hp [hinc [hk hb]]] hc].                                                                                                                                                                                                                                                                                                   (* one more word *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                  (* the precondition is unchanged *)
    split; first exact hinc.                                                                                                                                                                                                                                                                                                                (* inc is unchanged *)
    split; first smt().                                                                                                                                                                                                                                                                                                                     (* k + 1 <= 25 *)
    move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                     (* word k', lane l *)
    rewrite Array25.get_setE 1:/#.                                                                                                                                                                                                                                                                                                          (* word k was just written *)
    case: (k' = k{hr}) => [->|hne] /=.                                                                                                                                                                                                                                                                                                      (* the new word or an earlier one *)
    + by apply (x4_word_pk pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} l) => /#.                                                                                                                                                                                                                                                             (* the broadcast PK.seed word *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                      (* ... is unchanged *)
  auto => &hr hp.                                                                                                                                                                                                                                                                                                                           (* the loop entry and exit *)
  split; first smt().                                                                                                                                                                                                                                                                                                                       (* on entry: no word built yet *)
  move=> k0 st0 hc [hp' [hinc [hk hb]]].                                                                                                                                                                                                                                                                                                    (* on exit: the invariant, k0 >= n/8 *)
  have e : k0 = spx_n %/ 8 by smt().                                                                                                                                                                                                                                                                                                        (* so k0 = n/8 *)
  by rewrite -e.                                                                                                                                                                                                                                                                                                                            (* words 0 .. n/8 - 1 built *)
seq 12 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ x4_built st pkseed adrs w67 in_0 (spx_n %/ 8 + 4)).                                                                                                                                                                                                                      (* after ADRS: words n/8 .. n/8 + 3 built too *)
+ rcondf 8; first by auto.                                                                                                                                                                                                                                                                                                                  (* KP = 0: no per-lane key pair address *)
  auto => &hr [hp hb].                                                                                                                                                                                                                                                                                                                      (* the loop entry and exit *)
  have e4 : 2 ^ 2 = 4 by rewrite expr2.                                                                                                                                                                                                                                                                                                     (* the VPERMQ immediates ... *)
  rewrite e4 /=.                                                                                                                                                                                                                                                                                                                            (* ... are 0, 85 and 170 *)
  split; first exact hp.                                                                                                                                                                                                                                                                                                                    (* the precondition is unchanged *)
  move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                       (* word k', lane l *)
  rewrite !Array25.get_setE 1..4:/#.                                                                                                                                                                                                                                                                                                        (* the four words just written *)
  case: (k' = spx_n %/ 8 + 3) => h3 /=.                                                                                                                                                                                                                                                                                                     (* ADRS words 6 and 7 of each lane? *)
  + rewrite h3.                                                                                                                                                                                                                                                                                                                             (* word n/8 + 3 *)
    exact (x4_word_w67 pkseed{hr} adrs{hr} w67{hr} in_0{hr} l hl).                                                                                                                                                                                                                                                                          (* is lane l's pair from w67 *)
  case: (k' = spx_n %/ 8 + 2) => h2 /=.                                                                                                                                                                                                                                                                                                     (* ADRS words 4 and 5? *)
  + rewrite h2 vpermq2_lane //.                                                                                                                                                                                                                                                                                                             (* broadcast shared word 2 *)
    by rewrite (x4_word_adrs pkseed{hr} adrs{hr} w67{hr} in_0{hr} 2 l).                                                                                                                                                                                                                                                                     (* is block word n/8 + 2 *)
  case: (k' = spx_n %/ 8 + 1) => h1 /=.                                                                                                                                                                                                                                                                                                     (* ADRS words 2 and 3? *)
  + rewrite h1 vpermq1_lane //.                                                                                                                                                                                                                                                                                                             (* broadcast shared word 1 *)
    by rewrite (x4_word_adrs pkseed{hr} adrs{hr} w67{hr} in_0{hr} 1 l).                                                                                                                                                                                                                                                                     (* is block word n/8 + 1 *)
  case: (k' = spx_n %/ 8) => h0 /=.                                                                                                                                                                                                                                                                                                         (* ADRS words 0 and 1? *)
  + rewrite h0 vpermq0_lane //.                                                                                                                                                                                                                                                                                                             (* broadcast shared word 0 *)
    by rewrite -(x4_word_adrs pkseed{hr} adrs{hr} w67{hr} in_0{hr} 0 l).                                                                                                                                                                                                                                                                    (* is block word n/8 *)
  by apply hb => /#.                                                                                                                                                                                                                                                                                                                        (* an earlier word is unchanged *)
seq 3 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ x4_built st pkseed adrs w67 in_0 (spx_n %/ 8 + 4 + spx_n %/ 8)).                                                                                                                                                                                                          (* after the M loop: words up to 2n/8 + 3 built *)
+ while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ inc = spx_n %/ 8 /\ 0 <= k <= inc /\ x4_built st pkseed adrs w67 in_0 (spx_n %/ 8 + 4 + k)).
  + auto => &hr [[hp [hinc [hk hb]]] hc].                                                                                                                                                                                                                                                                                                   (* one more word *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                  (* the precondition is unchanged *)
    split; first exact hinc.                                                                                                                                                                                                                                                                                                                (* inc is unchanged *)
    split; first smt().                                                                                                                                                                                                                                                                                                                     (* k + 1 <= 25 *)
    move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                     (* word k', lane l *)
    rewrite Array25.get_setE 1:/#.                                                                                                                                                                                                                                                                                                          (* word k was just written *)
    case: (k' = spx_n %/ 8 + 4 + k{hr}) => hk3 /=.                                                                                                                                                                                                                                                                                          (* the new word or an earlier one *)
    + rewrite hk3 transpose_lane //.                                                                                                                                                                                                                                                                                                        (* lane l of the transpose is input word t_l *)
      have : l = 0 \/ l = 1 \/ l = 2 \/ l = 3 by smt().                                                                                                                                                                                                                                                                                     (* one of the four lanes *)
      case=> [->|[->|[->|->]]] /=.                                                                                                                                                                                                                                                                                                          (* one goal per lane *)
      + by rewrite -(x4_word_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 0) 1:/#.                                                                                                                                                                                                                                                         (* lane 0: M_0 word k *)
      + by rewrite -(x4_word_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 1) 1:/#.                                                                                                                                                                                                                                                         (* lane 1: M_1 word k *)
      + by rewrite -(x4_word_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 2) 1:/#.                                                                                                                                                                                                                                                         (* lane 2: M_2 word k *)
      by rewrite -(x4_word_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 3) 1:/#.                                                                                                                                                                                                                                                           (* lane 3: M_3 word k *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                      (* ... is unchanged *)
  auto => &hr [hp hb].                                                                                                                                                                                                                                                                                                                      (* the loop entry and exit *)
  split; first smt().                                                                                                                                                                                                                                                                                                                       (* on entry: no word built yet *)
  move=> k0 st0 hc [hp' [hinc [hk hb']]].                                                                                                                                                                                                                                                                                                   (* on exit: the invariant, k0 >= n/8 *)
  have e : k0 = spx_n %/ 8 by smt().                                                                                                                                                                                                                                                                                                        (* so k0 = n/8 *)
  split; first exact hp'.                                                                                                                                                                                                                                                                                                                   (* the precondition holds *)
  by move: hb'; rewrite e.                                                                                                                                                                                                                                                                                                                  (* words 0 .. 2n/8 + 3 built *)
seq 4 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ x4_built st pkseed adrs w67 in_0 25).                                                                                                                                                                                                                                     (* after the padding and the zero fill: all 25 words built *)
+ rcondf 1; first by auto => &hr _; smt(spx_n_cases).                                                                                                                                                                                                                                                                                       (* the 0x1F is never in word 16: the separate rate-bit word *)
  while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ v = W256.zero /\ (spx_n + 32 + spx_n) %/ 8 + 1 <= k <= 25
         /\ forall k', 0 <= k' < 25 => (k' < k \/ k' = 16) => forall l, 0 <= l < 4 => st.[k'] \bits64 l = (x4_block pkseed adrs w67 in_0 l).[k']).
  + auto => &hr [[hp [hv [hk hb]]] hc].                                                                                                                                                                                                                                                                                                     (* one more word *)
    case: (k{hr} = 16) => h16.                                                                                                                                                                                                                                                                                                              (* word 16 is skipped *)
    + rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                     (* word 16: nothing written *)
      split; first exact hp.                                                                                                                                                                                                                                                                                                                (* the precondition is unchanged *)
      split; first exact hv.                                                                                                                                                                                                                                                                                                                (* v is still zero *)
      split; first smt().                                                                                                                                                                                                                                                                                                                   (* k + 1 <= 25 *)
      move=> k' hk' hor l hl.                                                                                                                                                                                                                                                                                                               (* word k', lane l *)
      by apply hb => /#.                                                                                                                                                                                                                                                                                                                    (* word 16 was built before the loop *)
    rewrite ifT 1:/#.                                                                                                                                                                                                                                                                                                                       (* another word: zero written *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                  (* the precondition is unchanged *)
    split; first exact hv.                                                                                                                                                                                                                                                                                                                  (* v is still zero *)
    split; first smt().                                                                                                                                                                                                                                                                                                                     (* k + 1 <= 25 *)
    move=> k' hk' hor l hl.                                                                                                                                                                                                                                                                                                                 (* word k', lane l *)
    rewrite Array25.get_setE 1:/#.                                                                                                                                                                                                                                                                                                          (* word k was just written *)
    case: (k' = k{hr}) => hkk /=.                                                                                                                                                                                                                                                                                                           (* the new word or an earlier one *)
    + rewrite hv zero_lane // hkk.                                                                                                                                                                                                                                                                                                          (* zero in every lane ... *)
      by rewrite (x4_word_zero pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} l) 1:/#.                                                                                                                                                                                                                                                          (* ... as the block word *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                      (* ... is unchanged *)
  auto => &hr [hp hb].                                                                                                                                                                                                                                                                                                                      (* the loop entry and exit *)
  have hs : (spx_n + 32 + spx_n) %/ 8 = spx_n %/ 8 + 4 + spx_n %/ 8 by smt(spx_n_cases).                                                                                                                                                                                                                                                    (* the padding word follows M *)
  split.                                                                                                                                                                                                                                                                                                                                    (* entry, then exit *)
  + split; first exact hp.                                                                                                                                                                                                                                                                                                                  (* the precondition holds *)
    split; first done.                                                                                                                                                                                                                                                                                                                      (* v is zero *)
    split; first smt().                                                                                                                                                                                                                                                                                                                     (* k + 1 <= 25 *)
    move=> k' hk' hor l hl.                                                                                                                                                                                                                                                                                                                 (* word k', lane l *)
    rewrite !Array25.get_setE 1,2:/#.                                                                                                                                                                                                                                                                                                       (* the 0x1F and rate-bit words just written *)
    case: (k' = 16) => h16 /=.                                                                                                                                                                                                                                                                                                              (* word 16? *)
    + by rewrite h16 pad80_lane // x4_word_rate.                                                                                                                                                                                                                                                                                            (* the rate bit 0x80 *)
    case: (k' = (spx_n + 32 + spx_n) %/ 8) => hp1 /=.                                                                                                                                                                                                                                                                                       (* the padding word? *)
    + by rewrite ifF 1:/# hp1 pad1F_lane // x4_word_pad.                                                                                                                                                                                                                                                                                    (* the 0x1F *)
    rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                       (* an earlier word ... *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                      (* ... is unchanged *)
  move=> k0 st0 hc [hp' [hv [hk hb']]].                                                                                                                                                                                                                                                                                                     (* on exit: k0 >= 25 *)
  split; first exact hp'.                                                                                                                                                                                                                                                                                                                   (* the precondition holds *)
  move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                       (* word k', lane l *)
  by apply hb' => /#.                                                                                                                                                                                                                                                                                                                       (* all 25 words built *)
seq 1 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ (forall l, 0 <= l < 4 => st4x_get st l = keccak_f1600_op (x4_block pkseed adrs w67 in_0 l))).                                                                                                                                                                             (* the four-way permutation: Keccak-f on every lane *)
+ ecall (_keccakf1600_avx2x4_correct st).                                                                                                                                                                                                                                                                                                   (* the permutation of every lane *)
  skip => &hr [hp hb] st' ->.                                                                                                                                                                                                                                                                                                               (* the built state, its permutation *)
  split; first exact hp.                                                                                                                                                                                                                                                                                                                    (* the precondition is unchanged *)
  move=> l hl.                                                                                                                                                                                                                                                                                                                              (* lane l *)
  rewrite st4x_get_map //.                                                                                                                                                                                                                                                                                                                  (* lane l of the result is Keccak-f of lane l ... *)
  congr.                                                                                                                                                                                                                                                                                                                                    (* ... of the built state, which is ... *)
  apply Array25.ext_eq => k hk.                                                                                                                                                                                                                                                                                                             (* word by word: word k *)
  rewrite st4x_getiE //.                                                                                                                                                                                                                                                                                                                    (* lane l of word k *)
  exact (hb k hk l hl).                                                                                                                                                                                                                                                                                                                     (* ... the block of lane l *)
while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ (forall l, 0 <= l < 4 => st4x_get st l = keccak_f1600_op (x4_block pkseed adrs w67 in_0 l)) /\ 0 <= l <= 4 /\ (forall l', 0 <= l' < l => forall i, 0 <= i < spx_n => out.[l' * spx_n + i] = (st.[i %/ 8] \bits64 l') \bits8 (i %% 8))).                                     (* the output: lanes 0 .. l - 1 copied *)
+ wp.                                                                                                                                                                                                                                                                                                                                       (* inc and k *)
  while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ (forall l, 0 <= l < 4 => st4x_get st l = keccak_f1600_op (x4_block pkseed adrs w67 in_0 l)) /\ 0 <= l < 4 /\ inc = spx_n %/ 8 /\ 0 <= k <= inc /\ (forall l', 0 <= l' < l => forall i, 0 <= i < spx_n => out.[l' * spx_n + i] = (st.[i %/ 8] \bits64 l') \bits8 (i %% 8))
         /\ forall i, 0 <= i < 8 * k => out.[l * spx_n + i] = (st.[i %/ 8] \bits64 l) \bits8 (i %% 8)).                                                                                                                                                                                                                                     (* lane l: words 0 .. k - 1 copied *)
  + auto => &hr [[hp [hP [hl [hinc [hk [hprev hcur]]]]]] hc].                                                                                                                                                                                                                                                                               (* one more word *)
    rewrite (x4_read_lane st{hr} k{hr} l{hr}) 1,2:/#.                                                                                                                                                                                                                                                                                       (* the read: lane l of word k *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                  (* the precondition is unchanged *)
    split; first exact hP.                                                                                                                                                                                                                                                                                                                  (* the permuted state is unchanged *)
    split; first exact hl.                                                                                                                                                                                                                                                                                                                  (* l is unchanged *)
    split; first exact hinc.                                                                                                                                                                                                                                                                                                                (* inc is unchanged *)
    split; first smt().                                                                                                                                                                                                                                                                                                                     (* 0 <= k + 1 <= inc *)
    split.                                                                                                                                                                                                                                                                                                                                  (* the earlier lanes, then lane l *)
    + move=> l' hl' i hi.                                                                                                                                                                                                                                                                                                                   (* byte i of an earlier lane l' *)
      rewrite out_store 1..3:/#.                                                                                                                                                                                                                                                                                                            (* the store is in lane l ... *)
      rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                     (* ... not in lane l' *)
      exact (hprev l' hl' i hi).                                                                                                                                                                                                                                                                                                            (* unchanged *)
    move=> i hi.                                                                                                                                                                                                                                                                                                                            (* byte i of lane l *)
    rewrite out_store 1..3:/#.                                                                                                                                                                                                                                                                                                              (* the store at bytes 8k .. 8k + 7 of lane l *)
    case: (i < 8 * k{hr}) => hik.                                                                                                                                                                                                                                                                                                           (* an earlier byte? *)
    + rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                     (* not stored to now ... *)
      by apply hcur => /#.                                                                                                                                                                                                                                                                                                                  (* ... and unchanged *)
    rewrite ifT 1:/#.                                                                                                                                                                                                                                                                                                                       (* a stored byte *)
    have e1 : i %/ 8 = k{hr} by smt().                                                                                                                                                                                                                                                                                                      (* of word k ... *)
    have e2 : l{hr} * spx_n + i - (l{hr} * spx_n + 8 * k{hr}) = i %% 8 by smt().                                                                                                                                                                                                                                                            (* ... byte i mod 8 *)
    by rewrite e1 e2.                                                                                                                                                                                                                                                                                                                       (* the same byte *)
  auto => &hr [[hp [hP [hl hprev]]] hc].                                                                                                                                                                                                                                                                                                    (* lane l: entry and exit of the inner loop *)
  split.                                                                                                                                                                                                                                                                                                                                    (* entry, then exit *)
  + do! (split; first smt()).                                                                                                                                                                                                                                                                                                               (* the invariant on entry *)
    smt().                                                                                                                                                                                                                                                                                                                                  (* no byte of lane l copied yet *)
  move=> k0 out0 hc' [hp' [hP' [hl' [hinc [hk [hprev' hcur]]]]]].                                                                                                                                                                                                                                                                           (* on exit: k0 = n/8 *)
  split; first exact hp'.                                                                                                                                                                                                                                                                                                                   (* the precondition holds *)
  split; first exact hP'.                                                                                                                                                                                                                                                                                                                   (* the permuted state is unchanged *)
  split; first smt().                                                                                                                                                                                                                                                                                                                       (* 0 <= l + 1 <= 4 *)
  move=> l' hl'' i hi.                                                                                                                                                                                                                                                                                                                      (* byte i of lane l' <= l *)
  case: (l' = l{hr}) => [->|hne].                                                                                                                                                                                                                                                                                                           (* lane l, or an earlier one *)
  + by apply hcur; smt().                                                                                                                                                                                                                                                                                                                   (* lane l: all n bytes copied *)
  by apply hprev'; smt().                                                                                                                                                                                                                                                                                                                   (* an earlier lane: unchanged *)
auto => &hr [hp hP].                                                                                                                                                                                                                                                                                                                        (* the output loops: entry and exit *)
split; first smt().                                                                                                                                                                                                                                                                                                                         (* on entry: no lane copied yet *)
move=> l0 out0 hc [hp' [hP' [hl hall]]].                                                                                                                                                                                                                                                                                                    (* on exit: all four lanes copied *)
move=> l hl'.                                                                                                                                                                                                                                                                                                                               (* lane l *)
case: hp' => hin [hpk [ha hw]].                                                                                                                                                                                                                                                                                                             (* the unchanged inputs *)
rewrite -hin -hpk -ha -hw.                                                                                                                                                                                                                                                                                                                  (* in terms of the procedure's variables *)
rewrite F_shake -shake_squeeze.                                                                                                                                                                                                                                                                                                             (* F is the squeeze of the absorbed block of lane l *)
apply (eq_from_nth W8.zero).                                                                                                                                                                                                                                                                                                                (* compare the bytes ... *)
+ by rewrite size_mkseq size_SQUEEZE1600 //; smt().                                                                                                                                                                                                                                                                                         (* ... both n of them ... *)
move=> i; rewrite size_mkseq => hi.                                                                                                                                                                                                                                                                                                         (* ... one by one: byte i *)
rewrite nth_mkseq 1:/# /=.                                                                                                                                                                                                                                                                                                                  (* byte l n + i of out *)
rewrite squeeze_byte_n 1:/#.                                                                                                                                                                                                                                                                                                                (* byte i of the squeeze: byte i mod 8 of word i / 8 *)
rewrite (hall l _ i _) 1,2:/#.                                                                                                                                                                                                                                                                                                              (* the loops copied lane l of the permuted state *)
rewrite -(hP' l hl').                                                                                                                                                                                                                                                                                                                       (* which is Keccak-f of the block of lane l *)
by rewrite st4x_getiE 1,2:/#.                                                                                                                                                                                                                                                                                                               (* lane l of word i / 8 *)
qed.

(* Here we prove the overall statement: thash_x4_n____thash_x4 terminates
   and its output is correct w.r.t. the specification. *)
lemma thash_x4_n____thash_x4_ph (_in : W8.t Array_sk_bytes.t) (_pk : W8.t Array_spx_n.t) (_a _w : W32.t Array8.t) :
  phoare [M.thash_x4_n____thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = F p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane _a _w l)) (x4_in _in l)] = 1%r.
proof.
by conseq thash_x4_n____thash_x4_ll (thash_x4_n____thash_x4_correct _in _pk _a _w). (* combine termination and correctness *)
qed.

(* Here we prove that thash_x4_n__thash_x4 always terminates. *)
lemma thash_x4_n__thash_x4_ll : islossless M.thash_x4_n__thash_x4.
proof.
proc.                              (* replace the procedure by its body *)
by call thash_x4_n____thash_x4_ll. (* it calls thash_x4_n____thash_x4, which terminates *)
qed.

(* Here we prove that if thash_x4_n__thash_x4 terminates, its output is
   correct: F of FIPS 205 in every lane, as for thash_x4_n____thash_x4,
   which it calls. *)
lemma thash_x4_n__thash_x4_correct (_in : W8.t Array_sk_bytes.t) (_pk : W8.t Array_spx_n.t) (_a _w : W32.t Array8.t) :
  hoare [M.thash_x4_n__thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = F p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane _a _w l)) (x4_in _in l)].
proof.
proc.                                                        (* replace the procedure by its body *)
ecall (thash_x4_n____thash_x4_correct in_0 pkseed adrs w67). (* the call computes F in every lane *)
by auto.                                                     (* the arguments are the inputs *)
qed.

(* Here we prove the overall statement: thash_x4_n__thash_x4 terminates
   and its output is correct w.r.t. the specification. *)
lemma thash_x4_n__thash_x4_ph (_in : W8.t Array_sk_bytes.t) (_pk : W8.t Array_spx_n.t) (_a _w : W32.t Array8.t) :
  phoare [M.thash_x4_n__thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = F p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane _a _w l)) (x4_in _in l)] = 1%r.
proof.
by conseq thash_x4_n__thash_x4_ll (thash_x4_n__thash_x4_correct _in _pk _a _w). (* combine termination and correctness *)
qed.

(* Here we prove that thash_x4_n_kp____thash_x4 (M of n bytes, per-lane key pair addresses) always terminates. *)
lemma thash_x4_n_kp____thash_x4_ll : islossless M.thash_x4_n_kp____thash_x4.
proof.
proc.                        (* replace the procedure by its body *)
while (true) (4 - l).        (* the output: l counts up to 4 lanes *)
+ move=> z.                  (* the variant before the step *)
  wp.                        (* the lane counter *)
  while (true) (inc - k).    (* the n/8 words of lane l *)
  + move=> z'.               (* the variant before the step *)
    by auto; smt().          (* one more word, closer to n/8 *)
  by auto; smt().            (* the inner loop stops; one more lane *)
wp.                          (* l <- 0 *)
call _keccakf1600_avx2x4_ll. (* the four-way permutation terminates *)
while (true) (25 - k).       (* zeros in the rest of the state: k counts up to 25 *)
+ move=> z.                  (* the variant before the step *)
  by auto; smt().            (* one more word, closer to 25 *)
wp.                          (* the padding *)
while (true) (inc - k).      (* M: k counts up to its number of words *)
+ move=> z.                  (* the variant before the step *)
  by auto; smt().            (* one more word *)
wp.                          (* ADRS *)
while (true) (inc - k).      (* PK.seed: k counts up to n/8 *)
+ move=> z.                  (* the variant before the step *)
  by auto; smt().            (* one more word, closer to n/8 *)
by auto; smt().              (* every loop stops *)
qed.

(* Here we prove that thash_x4_n_kp__thash_x4 always terminates. *)
lemma thash_x4_n_kp__thash_x4_ll : islossless M.thash_x4_n_kp__thash_x4.
proof.
proc.                                 (* replace the procedure by its body *)
by call thash_x4_n_kp____thash_x4_ll. (* it calls thash_x4_n_kp____thash_x4, which terminates *)
qed.

(* Here we prove that thash_x4_2n____thash_x4 (M of 2n bytes) always terminates. *)
lemma thash_x4_2n____thash_x4_ll : islossless M.thash_x4_2n____thash_x4.
proof.
proc.                        (* replace the procedure by its body *)
while (true) (4 - l).        (* the output: l counts up to 4 lanes *)
+ move=> z.                  (* the variant before the step *)
  wp.                        (* the lane counter *)
  while (true) (inc - k).    (* the n/8 words of lane l *)
  + move=> z'.               (* the variant before the step *)
    by auto; smt().          (* one more word, closer to n/8 *)
  by auto; smt().            (* the inner loop stops; one more lane *)
wp.                          (* l <- 0 *)
call _keccakf1600_avx2x4_ll. (* the four-way permutation terminates *)
while (true) (25 - k).       (* zeros in the rest of the state: k counts up to 25 *)
+ move=> z.                  (* the variant before the step *)
  by auto; smt().            (* one more word, closer to 25 *)
wp.                          (* the padding *)
while (true) (inc - k).      (* M: k counts up to its number of words *)
+ move=> z.                  (* the variant before the step *)
  by auto; smt().            (* one more word *)
wp.                          (* ADRS *)
while (true) (inc - k).      (* PK.seed: k counts up to n/8 *)
+ move=> z.                  (* the variant before the step *)
  by auto; smt().            (* one more word, closer to n/8 *)
by auto; smt().              (* every loop stops *)
qed.

(* Here we prove that thash_x4_2n__thash_x4 always terminates. *)
lemma thash_x4_2n__thash_x4_ll : islossless M.thash_x4_2n__thash_x4.
proof.
proc.                               (* replace the procedure by its body *)
by call thash_x4_2n____thash_x4_ll. (* it calls thash_x4_2n____thash_x4, which terminates *)
qed.

(* Here we prove that thash_x4_n__thash_x4_io always terminates. *)
lemma thash_x4_n__thash_x4_io_ll : islossless M.thash_x4_n__thash_x4_io.
proof.
proc.                           (* replace the procedure by its body *)
wp.                             (* the copy of the result back into io *)
call thash_x4_n____thash_x4_ll. (* thash_x4_n____thash_x4 terminates *)
by auto.                        (* the argument copy terminates *)
qed.

(* Here we prove that if thash_x4_n__thash_x4_io terminates, its output is
   correct: F of FIPS 205 in every lane, on the four messages io held
   before, which it overwrites. *)
lemma thash_x4_n__thash_x4_io_correct (_in : W8.t Array_sk_bytes.t) (_pk : W8.t Array_spx_n.t) (_a _w : W32.t Array8.t) :
  hoare [M.thash_x4_n__thash_x4_io :
           io = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = F p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane _a _w l)) (x4_in _in l)].
proof.
proc.                                                      (* replace the procedure by its body *)
wp.                                                        (* the copy of the result back into io *)
ecall (thash_x4_n____thash_x4_correct io pkseed adrs w67). (* the call computes F in every lane *)
auto => &hr [-> [-> [-> ->]]] r hr l hl.                   (* its result, lane l *)
rewrite -(hr l hl).                                        (* the lane of the result *)
apply eq_in_mkseq => i hi /=.                              (* byte by byte: byte i *)
rewrite Array_sk_bytes.initiE /=; first smt().             (* a byte of the copy ... *)
rewrite ifT //; smt().                                     (* ... is the result's byte *)
qed.

(* Here we prove the overall statement: thash_x4_n__thash_x4_io terminates
   and its output is correct w.r.t. the specification. *)
lemma thash_x4_n__thash_x4_io_ph (_in : W8.t Array_sk_bytes.t) (_pk : W8.t Array_spx_n.t) (_a _w : W32.t Array8.t) :
  phoare [M.thash_x4_n__thash_x4_io :
           io = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = F p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane _a _w l)) (x4_in _in l)] = 1%r.
proof.
by conseq thash_x4_n__thash_x4_io_ll (thash_x4_n__thash_x4_io_correct _in _pk _a _w). (* combine termination and correctness *)
qed.


(* ------------------------------------------------------------------ *)
(* thash_x4_2n: four H at once (M of 2n bytes)                        *)

(* The 2n-byte messages of the four lanes are an Array_lanes2_bytes:
   read it with .[_]. *)
import Array_lanes2_bytes.

(* M_l, the message of lane l (thash_x4_2n): 2n bytes of the input from
   offset 2 l n. *)
op x4_in2 (inp : W8.t Array_lanes2_bytes.t) (l : int) : W8.t list =
  mkseq (fun i => inp.[l * (2 * spx_n) + i]) (2 * spx_n).

(* The input lane l hashes: PK.seed || ADRS_l || M_l. *)
op x4_input2 (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (l : int) : W8.t list =
  Array_spx_n.to_list pk ++ adrs_bytes (adrs_lane a w67 l) ++ x4_in2 inp l.

(* The input of a lane has 3n + 32 bytes. *)
lemma size_x4_input2 (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (l : int) :
  size (x4_input2 pk a w67 inp l) = 3 * spx_n + 32.
proof.
rewrite /x4_input2 /x4_in2 !size_cat Array_spx_n.size_to_list size_adrs_bytes size_mkseq. (* n, 32 and 2n bytes *)
smt(ge0_spx_n).                                                                           (* max 0 n = n *)
qed.

(* Byte i of the padded block of lane l: PK.seed, ADRS_l, M_l, then the
   padding. *)
lemma blockbyte_x4_2 (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (l i : int) :
  0 <= i =>
  blockbyte (x4_input2 pk a w67 inp l) i
  = if i < spx_n then pk.[i]
    else if i < spx_n + 32 then nth W8.zero (adrs_bytes (adrs_lane a w67 l)) (i - spx_n)
    else if i < 3 * spx_n + 32 then inp.[l * (2 * spx_n) + (i - spx_n - 32)]
    else if i = 3 * spx_n + 32 then W8.of_int 31
    else if i = 135 then W8.of_int 128
    else W8.zero.
proof.
move=> hi.                                                   (* a byte position *)
have hn := spx_n_bounds.                                     (* n is 16, 24 or 32 *)
rewrite /blockbyte size_x4_input2 /x4_input2 -!catA.         (* PK.seed ++ (ADRS_l ++ M_l), then the padding *)
case: (i < 3 * spx_n + 32) => h3.                            (* in the input, or in the padding? *)
- rewrite !nth_cat Array_spx_n.size_to_list size_adrs_bytes. (* in PK.seed, ADRS_l or M_l? *)
  have -> : max 0 spx_n = spx_n by smt().                    (* PK.seed has n bytes *)
  case: (i < spx_n) => h1.                                   (* in PK.seed, or after it? *)
  + by rewrite nth_to_list_n /#.                             (* in PK.seed *)
  case: (i - spx_n < 32) => h2.                              (* in ADRS_l, or after it? *)
  + smt().                                                   (* in ADRS_l *)
  rewrite /x4_in2 nth_mkseq 1:/# /=.                         (* in M_l *)
  smt().                                                     (* the same byte of the input *)
smt().                                                       (* in the padding: the same on both sides *)
qed.

(* The block lane l absorbs, before the permutation: PK.seed || ADRS_l ||
   M_l with the SHAKE padding. *)
op x4_block2 (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (l : int) : W64.t Array25.t =
  ABSORB1600 (W8.of_int 31) 136 (x4_input2 pk a w67 inp l).

(* Byte b of word k of the block of lane l is byte 8k + b of its padded
   input. *)
lemma x4_block2_byte (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (l k b : int) :
  0 <= k < 25 => 0 <= b < 8 =>
  (x4_block2 pk a w67 inp l).[k] \bits8 b = blockbyte (x4_input2 pk a w67 inp l) (8 * k + b).
proof.
move=> hk hb.                     (* a word and a byte in it *)
rewrite /x4_block2 block_byte //. (* one block *)
rewrite size_x4_input2.           (* of 2n + 32 bytes ... *)
smt(spx_n_bounds).                (* ... which is below 135 *)
qed.

(* Lane l of the PK.seed word k (k < n/8): broadcast, it is word k of the
   block. *)
lemma x4_word2_pk (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (k l : int) :
  0 <= k < spx_n %/ 8 => 0 <= l < 4 =>
  VPBROADCAST_4u64 (get64_direct (WArray_spx_n.init8 (fun i => pk.[i])) (8 * k)) \bits64 l
  = (x4_block2 pk a w67 inp l).[k].
proof.
move=> hk hl.                                                     (* a word of PK.seed and a lane *)
have hn := spx_n_bounds.                                          (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                            (* n is a multiple of 8 *)
rewrite VPBROADCAST_4u64_bits64 //.                               (* every lane holds the word *)
apply W8u8.wordP => b hb.                                         (* compare byte by byte: byte b *)
rewrite x4_block2_byte 1:/# // blockbyte_x4_2 1:/#.               (* byte 8k + b of the block ... *)
rewrite ifT 1:/#.                                                 (* ... is in PK.seed *)
rewrite WArray_spx_n.get64E W8u8.pack8bE // W8u8.Pack.initiE //=. (* byte 8k + b of the read ... *)
by rewrite /WArray_spx_n.init8 WArray_spx_n.initiE 1:/#.          (* ... is byte 8k + b of PK.seed *)
qed.

(* The shared ADRS word j (j < 3, ADRS words 2j, 2j + 1), byte swapped:
   it is word n/8 + j of the block of every lane. *)
lemma x4_word2_adrs (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (j l : int) :
  0 <= j < 3 => 0 <= l < 4 =>
  VPSHUFB_256 (get256_direct (WArray32.init32 (fun i => a.[i])) 0) thash_x4_n__THASH_X4_BSWAP32 \bits64 j
  = (x4_block2 pk a w67 inp l).[spx_n %/ 8 + j].
proof.
move=> hj hl.                                       (* a shared ADRS word and a lane *)
have hn := spx_n_bounds.                            (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                              (* n is a multiple of 8 *)
apply W8u8.wordP => b hb.                           (* compare byte by byte: byte b *)
rewrite (adrs_shared_byte a w67 j l b) //.          (* byte 8j + b of ADRS_l *)
rewrite x4_block2_byte 1:/# // blockbyte_x4_2 1:/#. (* byte n + 8j + b of the block ... *)
rewrite ifF 1:/# ifT 1:/#.                          (* ... is in ADRS_l *)
congr.                                              (* at the same position *)
smt().                                              (* n + 8j + b - n = 8j + b *)
qed.

(* The per-lane ADRS word (ADRS words 6 and 7 of each lane, from w67),
   byte swapped: lane l of it is word n/8 + 3 of the block of lane l. *)
lemma x4_word2_w67 (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (l : int) :
  0 <= l < 4 =>
  VPSHUFB_256 (get256_direct (WArray32.init32 (fun i => w67.[i])) 0) thash_x4_n__THASH_X4_BSWAP32 \bits64 l
  = (x4_block2 pk a w67 inp l).[spx_n %/ 8 + 3].
proof.
move=> hl.                                          (* a lane *)
have hn := spx_n_bounds.                            (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                              (* n is a multiple of 8 *)
apply W8u8.wordP => b hb.                           (* compare byte by byte: byte b *)
rewrite (adrs_lane_byte a w67 l b) //.              (* byte 24 + b of ADRS_l *)
rewrite x4_block2_byte 1:/# // blockbyte_x4_2 1:/#. (* byte n + 24 + b of the block ... *)
rewrite ifF 1:/# ifT 1:/#.                          (* ... is in ADRS_l *)
congr.                                              (* at the same position *)
smt().                                              (* n + 24 + b - n = 24 + b *)
qed.

(* Word k of M_l (k < 2n/8), read from the input at 2 l n + 8k: it is
   word n/8 + 4 + k of the block of lane l. *)
lemma x4_word2_in (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (k l : int) :
  0 <= k < (2 * spx_n) %/ 8 => 0 <= l < 4 =>
  WArray_lanes2_bytes.get64_direct (WArray_lanes2_bytes.init8 (fun i => inp.[i])) (l * (2 * spx_n) + 8 * k)
  = (x4_block2 pk a w67 inp l).[spx_n %/ 8 + 4 + k].
proof.
move=> hk hl.                                                            (* a word of M_l and a lane *)
have hn := spx_n_bounds.                                                 (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                                   (* n is a multiple of 8 *)
apply W8u8.wordP => b hb.                                                (* compare byte by byte: byte b *)
rewrite x4_block2_byte 1:/# // blockbyte_x4_2 1:/#.                      (* byte n + 32 + 8k + b of the block ... *)
rewrite ifF 1:/# ifF 1:/# ifT 1:/#.                                      (* ... is in M_l *)
rewrite WArray_lanes2_bytes.get64E W8u8.pack8bE // W8u8.Pack.initiE //=. (* byte b of the read ... *)
rewrite /WArray_lanes2_bytes.init8 WArray_lanes2_bytes.initiE 1:/# /=.   (* ... is an input byte *)
congr.                                                                   (* at the same position *)
smt().                                                                   (* 2 l n + 8k + b *)
qed.

(* The padding word (3n + 32)/8 of every lane is 0x1F, when the input
   ends before byte 128 (n < 32). *)
lemma x4_word2_pad (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (l : int) :
  spx_n <> 32 =>
  (x4_block2 pk a w67 inp l).[(spx_n + 32 + 2 * spx_n) %/ 8] = W64.of_int 31.
proof.
move=> h32.                                                                       (* n is 16 or 24 *)
have hn := spx_n_bounds.                                                          (* n is 16, 24 or 32 *)
have hp : (spx_n + 32 + 2 * spx_n) %/ 8 * 8 = 3 * spx_n + 32 by smt(spx_n_cases). (* the input ends at a word boundary *)
apply W8u8.wordP => b hb.                                                         (* compare byte by byte: byte b *)
rewrite x4_block2_byte 1:/# // blockbyte_x4_2 1:/#.                               (* byte 3n + 32 + b of the block *)
rewrite w64_1F_byte //.                                                           (* 0x1F, then zeros *)
case: (b = 0) => hb0.                                                             (* the first byte? *)
+ smt().                                                                          (* byte 0: the 0x1F right after the input *)
smt(spx_n_cases).                                                                 (* then zeros: byte 135 is in word 16, not here *)
qed.

(* When the input ends at byte 128 (n = 32), word 16 of every lane holds
   both the 0x1F and the rate bit 0x80. *)
lemma x4_word2_pad9F (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (l : int) :
  spx_n = 32 =>
  (x4_block2 pk a w67 inp l).[(spx_n + 32 + 2 * spx_n) %/ 8] = W64.of_int 9223372036854775839.
proof.
move=> h32.                                         (* n = 32 *)
apply W8u8.wordP => b hb.                           (* compare byte by byte: byte b *)
rewrite x4_block2_byte 1:/# // blockbyte_x4_2 1:/#. (* byte 128 + b of the block *)
rewrite w64_9F_byte //.                             (* 0x1F, zeros, 0x80 *)
smt().                                              (* 0x1F at byte 128, 0x80 at byte 135, zeros between *)
qed.

(* Word 16 of every lane holds the rate bit when the input ends before
   byte 128 (n < 32): 0x80 in its last byte. *)
lemma x4_word2_rate (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (l : int) :
  spx_n <> 32 =>
  (x4_block2 pk a w67 inp l).[16] = W64.of_int 9223372036854775808.
proof.
move=> h32.                                    (* n is 16 or 24 *)
have hn := spx_n_bounds.                       (* n is 16, 24 or 32 *)
apply W8u8.wordP => b hb.                      (* compare byte by byte: byte b *)
rewrite x4_block2_byte // blockbyte_x4_2 1:/#. (* byte 128 + b of the block *)
rewrite w64_80_byte //.                        (* zeros, then 0x80 *)
smt(spx_n_cases).                              (* past the input and the 0x1F; 0x80 at byte 135 *)
qed.

(* The other words, after the padding word and apart from word 16, are
   zero. *)
lemma x4_word2_zero (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (k l : int) :
  (spx_n + 32 + 2 * spx_n) %/ 8 < k < 25 => k <> 16 =>
  (x4_block2 pk a w67 inp l).[k] = W64.zero.
proof.
move=> hk h16.                                                                    (* a word after the padding word, not word 16 *)
have hn := spx_n_bounds.                                                          (* n is 16, 24 or 32 *)
have hp : (spx_n + 32 + 2 * spx_n) %/ 8 * 8 = 3 * spx_n + 32 by smt(spx_n_cases). (* the input ends at a word boundary *)
apply W8u8.wordP => b hb.                                                         (* compare byte by byte: byte b *)
rewrite x4_block2_byte 1:/# // blockbyte_x4_2 1:/#.                               (* byte 8k + b of the block *)
rewrite w64_0_byte //.                                                            (* zeros *)
by rewrite !ifF /#.                                                               (* past the input and the 0x1F, not byte 135 *)
qed.

(* The four-way state holds the blocks of the four lanes in its words
   0 .. K-1: lane l of word k is word k of the block of lane l. *)
op x4_built2 (st : W256.t Array25.t) (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t)
            (inp : W8.t Array_lanes2_bytes.t) (K : int) : bool =
  forall k, 0 <= k < K => forall l, 0 <= l < 4 => st.[k] \bits64 l = (x4_block2 pk a w67 inp l).[k].

(* Here we prove that if thash_x4_2n____thash_x4 terminates, its output is
   correct: lane l of out is H of FIPS 205 on PK.seed, ADRS_l and M_l. *)
lemma thash_x4_2n____thash_x4_correct (_in : W8.t Array_lanes2_bytes.t) (_pk : W8.t Array_spx_n.t) (_a _w : W32.t Array8.t) :
  hoare [M.thash_x4_2n____thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = H p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane _a _w l)) (x4_in2 _in l)].
proof.
proc.                                                                                                                                                                                                                                                                                                                                        (* replace the procedure by its body *)
have hn := spx_n_bounds.                                                                                                                                                                                                                                                                                                                     (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                                                                                                                                                                                                                                                                                                       (* n is a multiple of 8 *)
seq 4 : (#pre /\ x4_built2 st pkseed adrs w67 in_0 (spx_n %/ 8)).                                                                                                                                                                                                                                                                            (* after the PK.seed loop: words 0 .. n/8 - 1 built *)
+ while (#pre /\ inc = spx_n %/ 8 /\ 0 <= k <= inc /\ x4_built2 st pkseed adrs w67 in_0 k).                                                                                                                                                                                                                                                  (* invariant: words 0 .. k - 1 built *)
  + auto => &hr [[hp [hinc [hk hb]]] hc].                                                                                                                                                                                                                                                                                                    (* one more word *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                   (* the precondition is unchanged *)
    split; first exact hinc.                                                                                                                                                                                                                                                                                                                 (* inc is unchanged *)
    split; first smt().                                                                                                                                                                                                                                                                                                                      (* k + 1 <= 25 *)
    move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                      (* word k', lane l *)
    rewrite Array25.get_setE 1:/#.                                                                                                                                                                                                                                                                                                           (* word k was just written *)
    case: (k' = k{hr}) => [->|hne] /=.                                                                                                                                                                                                                                                                                                       (* the new word or an earlier one *)
    + by apply (x4_word2_pk pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} l) => /#.                                                                                                                                                                                                                                                             (* the broadcast PK.seed word *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                       (* ... is unchanged *)
  auto => &hr hp.                                                                                                                                                                                                                                                                                                                            (* the loop entry and exit *)
  split; first smt().                                                                                                                                                                                                                                                                                                                        (* on entry: no word built yet *)
  move=> k0 st0 hc [hp' [hinc [hk hb]]].                                                                                                                                                                                                                                                                                                     (* on exit: the invariant, k0 >= n/8 *)
  have e : k0 = spx_n %/ 8 by smt().                                                                                                                                                                                                                                                                                                         (* so k0 = n/8 *)
  by rewrite -e.                                                                                                                                                                                                                                                                                                                             (* words 0 .. n/8 - 1 built *)
seq 12 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ x4_built2 st pkseed adrs w67 in_0 (spx_n %/ 8 + 4)).                                                                                                                                                                                                                      (* after ADRS: words n/8 .. n/8 + 3 built too *)
+ rcondf 8; first by auto.                                                                                                                                                                                                                                                                                                                   (* KP = 0: no per-lane key pair address *)
  auto => &hr [hp hb].                                                                                                                                                                                                                                                                                                                       (* the loop entry and exit *)
  have e4 : 2 ^ 2 = 4 by rewrite expr2.                                                                                                                                                                                                                                                                                                      (* the VPERMQ immediates ... *)
  rewrite e4 /=.                                                                                                                                                                                                                                                                                                                             (* ... are 0, 85 and 170 *)
  split; first exact hp.                                                                                                                                                                                                                                                                                                                     (* the precondition is unchanged *)
  move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                        (* word k', lane l *)
  rewrite !Array25.get_setE 1..4:/#.                                                                                                                                                                                                                                                                                                         (* the four words just written *)
  case: (k' = spx_n %/ 8 + 3) => h3 /=.                                                                                                                                                                                                                                                                                                      (* ADRS words 6 and 7 of each lane? *)
  + rewrite h3.                                                                                                                                                                                                                                                                                                                              (* word n/8 + 3 *)
    exact (x4_word2_w67 pkseed{hr} adrs{hr} w67{hr} in_0{hr} l hl).                                                                                                                                                                                                                                                                          (* is lane l's pair from w67 *)
  case: (k' = spx_n %/ 8 + 2) => h2 /=.                                                                                                                                                                                                                                                                                                      (* ADRS words 4 and 5? *)
  + rewrite h2 vpermq2_lane //.                                                                                                                                                                                                                                                                                                              (* broadcast shared word 2 *)
    by rewrite (x4_word2_adrs pkseed{hr} adrs{hr} w67{hr} in_0{hr} 2 l).                                                                                                                                                                                                                                                                     (* is block word n/8 + 2 *)
  case: (k' = spx_n %/ 8 + 1) => h1 /=.                                                                                                                                                                                                                                                                                                      (* ADRS words 2 and 3? *)
  + rewrite h1 vpermq1_lane //.                                                                                                                                                                                                                                                                                                              (* broadcast shared word 1 *)
    by rewrite (x4_word2_adrs pkseed{hr} adrs{hr} w67{hr} in_0{hr} 1 l).                                                                                                                                                                                                                                                                     (* is block word n/8 + 1 *)
  case: (k' = spx_n %/ 8) => h0 /=.                                                                                                                                                                                                                                                                                                          (* ADRS words 0 and 1? *)
  + rewrite h0 vpermq0_lane //.                                                                                                                                                                                                                                                                                                              (* broadcast shared word 0 *)
    by rewrite -(x4_word2_adrs pkseed{hr} adrs{hr} w67{hr} in_0{hr} 0 l).                                                                                                                                                                                                                                                                    (* is block word n/8 *)
  by apply hb => /#.                                                                                                                                                                                                                                                                                                                         (* an earlier word is unchanged *)
seq 3 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ x4_built2 st pkseed adrs w67 in_0 (spx_n %/ 8 + 4 + (2 * spx_n) %/ 8)).                                                                                                                                                                                                    (* after the M loop: words up to 3n/8 + 3 built *)
+ while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ inc = (2 * spx_n) %/ 8 /\ 0 <= k <= inc /\ x4_built2 st pkseed adrs w67 in_0 (spx_n %/ 8 + 4 + k)).
  + auto => &hr [[hp [hinc [hk hb]]] hc].                                                                                                                                                                                                                                                                                                    (* one more word *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                   (* the precondition is unchanged *)
    split; first exact hinc.                                                                                                                                                                                                                                                                                                                 (* inc is unchanged *)
    split; first smt().                                                                                                                                                                                                                                                                                                                      (* k + 1 <= 25 *)
    move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                      (* word k', lane l *)
    rewrite Array25.get_setE 1:/#.                                                                                                                                                                                                                                                                                                           (* word k was just written *)
    case: (k' = spx_n %/ 8 + 4 + k{hr}) => hk3 /=.                                                                                                                                                                                                                                                                                           (* the new word or an earlier one *)
    + rewrite hk3 transpose_lane //.                                                                                                                                                                                                                                                                                                         (* lane l of the transpose is input word t_l *)
      have : l = 0 \/ l = 1 \/ l = 2 \/ l = 3 by smt().                                                                                                                                                                                                                                                                                      (* one of the four lanes *)
      case=> [->|[->|[->|->]]] /=.                                                                                                                                                                                                                                                                                                           (* one goal per lane *)
      + by rewrite -(x4_word2_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 0) 1:/#.                                                                                                                                                                                                                                                         (* lane 0: M_0 word k *)
      + by rewrite -(x4_word2_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 1) 1:/#.                                                                                                                                                                                                                                                         (* lane 1: M_1 word k *)
      + by rewrite -(x4_word2_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 2) 1:/#.                                                                                                                                                                                                                                                         (* lane 2: M_2 word k *)
      by rewrite -(x4_word2_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 3) 1:/#.                                                                                                                                                                                                                                                           (* lane 3: M_3 word k *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                       (* ... is unchanged *)
  auto => &hr [hp hb].                                                                                                                                                                                                                                                                                                                       (* the loop entry and exit *)
  split; first smt().                                                                                                                                                                                                                                                                                                                        (* on entry: no word built yet *)
  move=> k0 st0 hc [hp' [hinc [hk hb']]].                                                                                                                                                                                                                                                                                                    (* on exit: the invariant, k0 >= 2n/8 *)
  have e : k0 = (2 * spx_n) %/ 8 by smt().                                                                                                                                                                                                                                                                                                   (* so k0 = n/8 *)
  split; first exact hp'.                                                                                                                                                                                                                                                                                                                    (* the precondition holds *)
  by move: hb'; rewrite e.                                                                                                                                                                                                                                                                                                                   (* words 0 .. 3n/8 + 3 built *)
seq 4 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ x4_built2 st pkseed adrs w67 in_0 25).                                                                                                                                                                                                                                     (* after the padding and the zero fill: all 25 words built *)
+ have hs : (spx_n + 32 + 2 * spx_n) %/ 8 = spx_n %/ 8 + 4 + (2 * spx_n) %/ 8 by smt(spx_n_cases).                                                                                                                                                                                                                                           (* the padding word follows M *)
  seq 1 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ forall k', 0 <= k' < 25 => (k' < (spx_n + 32 + 2 * spx_n) %/ 8 + 1 \/ k' = 16) => forall l, 0 <= l < 4 => st.[k'] \bits64 l = (x4_block2 pkseed adrs w67 in_0 l).[k']).                                                                                                  (* after the padding: the words up to the padding word, and word 16 *)
  + if.                                                                                                                                                                                                                                                                                                                                      (* the input ends at byte 128 (n = 32), or before *)
    + auto => &hr [[hp hb] hc].                                                                                                                                                                                                                                                                                                              (* n = 32: one word 0x9F *)
      have h32 : spx_n = 32 by smt(spx_n_cases).                                                                                                                                                                                                                                                                                             (* the input ends at byte 128 *)
      split; first exact hp.                                                                                                                                                                                                                                                                                                                 (* the precondition is unchanged *)
      move=> k' hk' hor l hl.                                                                                                                                                                                                                                                                                                                (* word k', lane l *)
      rewrite Array25.get_setE 1:/#.                                                                                                                                                                                                                                                                                                         (* the padding word just written *)
      case: (k' = (spx_n + 32 + 2 * spx_n) %/ 8) => hp1 /=.                                                                                                                                                                                                                                                                                  (* the padding word? *)
      + by rewrite hp1 pad9F_lane // x4_word2_pad9F.                                                                                                                                                                                                                                                                                         (* 0x1F and 0x80 in word 16 *)
      by apply hb => /#.                                                                                                                                                                                                                                                                                                                     (* an earlier word: unchanged *)
    auto => &hr [[hp hb] hc].                                                                                                                                                                                                                                                                                                                (* n < 32: 0x1F and 0x80 in two words *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                   (* the precondition is unchanged *)
    move=> k' hk' hor l hl.                                                                                                                                                                                                                                                                                                                  (* word k', lane l *)
    rewrite !Array25.get_setE 1,2:/#.                                                                                                                                                                                                                                                                                                        (* the 0x1F and rate-bit words just written *)
    case: (k' = 16) => h16 /=.                                                                                                                                                                                                                                                                                                               (* word 16? *)
    + by rewrite h16 pad80_lane // x4_word2_rate /#.                                                                                                                                                                                                                                                                                         (* the rate bit 0x80 *)
    case: (k' = (spx_n + 32 + 2 * spx_n) %/ 8) => hp1 /=.                                                                                                                                                                                                                                                                                    (* the padding word? *)
    + by rewrite ifF 1:/# hp1 pad1F_lane // x4_word2_pad /#.                                                                                                                                                                                                                                                                                 (* the 0x1F *)
    rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                        (* an earlier word ... *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                       (* ... is unchanged *)
  while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ v = W256.zero /\ (spx_n + 32 + 2 * spx_n) %/ 8 + 1 <= k <= 25
         /\ forall k', 0 <= k' < 25 => (k' < k \/ k' = 16) => forall l, 0 <= l < 4 => st.[k'] \bits64 l = (x4_block2 pkseed adrs w67 in_0 l).[k']).                                                                                                                                                                                          (* the zero fill: words up to k - 1, and word 16 *)
  + auto => &hr [[hp [hv [hk hb]]] hc].                                                                                                                                                                                                                                                                                                      (* one more word *)
    case: (k{hr} = 16) => h16.                                                                                                                                                                                                                                                                                                               (* word 16 is skipped *)
    + rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                      (* word 16: nothing written *)
      split; first exact hp.                                                                                                                                                                                                                                                                                                                 (* the precondition is unchanged *)
      split; first exact hv.                                                                                                                                                                                                                                                                                                                 (* v is still zero *)
      split; first smt().                                                                                                                                                                                                                                                                                                                    (* k + 1 <= 25 *)
      move=> k' hk' hor l hl.                                                                                                                                                                                                                                                                                                                (* word k', lane l *)
      by apply hb => /#.                                                                                                                                                                                                                                                                                                                     (* word 16 was built before the loop *)
    rewrite ifT 1:/#.                                                                                                                                                                                                                                                                                                                        (* another word: zero written *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                   (* the precondition is unchanged *)
    split; first exact hv.                                                                                                                                                                                                                                                                                                                   (* v is still zero *)
    split; first smt().                                                                                                                                                                                                                                                                                                                      (* k + 1 <= 25 *)
    move=> k' hk' hor l hl.                                                                                                                                                                                                                                                                                                                  (* word k', lane l *)
    rewrite Array25.get_setE 1:/#.                                                                                                                                                                                                                                                                                                           (* word k was just written *)
    case: (k' = k{hr}) => hkk /=.                                                                                                                                                                                                                                                                                                            (* the new word or an earlier one *)
    + rewrite hv zero_lane // hkk.                                                                                                                                                                                                                                                                                                           (* zero in every lane ... *)
      by rewrite (x4_word2_zero pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} l) 1:/#.                                                                                                                                                                                                                                                          (* ... as the block word *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                       (* ... is unchanged *)
  auto => &hr [hp hb].                                                                                                                                                                                                                                                                                                                       (* the loop entry and exit *)
  split.                                                                                                                                                                                                                                                                                                                                     (* entry, then exit *)
  + split; first exact hp.                                                                                                                                                                                                                                                                                                                   (* the precondition holds *)
    split; first done.                                                                                                                                                                                                                                                                                                                       (* v is zero *)
    split; first smt().                                                                                                                                                                                                                                                                                                                      (* k <= 25 *)
    exact hb.                                                                                                                                                                                                                                                                                                                                (* the padding words are built *)
  move=> k0 st0 hc [hp' [hv [hk hb']]].                                                                                                                                                                                                                                                                                                      (* on exit: k0 >= 25 *)
  split; first exact hp'.                                                                                                                                                                                                                                                                                                                    (* the precondition holds *)
  move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                        (* word k', lane l *)
  by apply hb' => /#.                                                                                                                                                                                                                                                                                                                        (* all 25 words built *)
seq 1 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ (forall l, 0 <= l < 4 => st4x_get st l = keccak_f1600_op (x4_block2 pkseed adrs w67 in_0 l))).                                                                                                                                                                             (* the four-way permutation: Keccak-f on every lane *)
+ ecall (_keccakf1600_avx2x4_correct st).                                                                                                                                                                                                                                                                                                    (* the permutation of every lane *)
  skip => &hr [hp hb] st' ->.                                                                                                                                                                                                                                                                                                                (* the built state, its permutation *)
  split; first exact hp.                                                                                                                                                                                                                                                                                                                     (* the precondition is unchanged *)
  move=> l hl.                                                                                                                                                                                                                                                                                                                               (* lane l *)
  rewrite st4x_get_map //.                                                                                                                                                                                                                                                                                                                   (* lane l of the result is Keccak-f of lane l ... *)
  congr.                                                                                                                                                                                                                                                                                                                                     (* ... of the built state, which is ... *)
  apply Array25.ext_eq => k hk.                                                                                                                                                                                                                                                                                                              (* word by word: word k *)
  rewrite st4x_getiE //.                                                                                                                                                                                                                                                                                                                     (* lane l of word k *)
  exact (hb k hk l hl).                                                                                                                                                                                                                                                                                                                      (* ... the block of lane l *)
while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ (forall l, 0 <= l < 4 => st4x_get st l = keccak_f1600_op (x4_block2 pkseed adrs w67 in_0 l)) /\ 0 <= l <= 4 /\ (forall l', 0 <= l' < l => forall i, 0 <= i < spx_n => out.[l' * spx_n + i] = (st.[i %/ 8] \bits64 l') \bits8 (i %% 8))).                                     (* the output: lanes 0 .. l - 1 copied *)
+ wp.                                                                                                                                                                                                                                                                                                                                        (* inc and k *)
  while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ (forall l, 0 <= l < 4 => st4x_get st l = keccak_f1600_op (x4_block2 pkseed adrs w67 in_0 l)) /\ 0 <= l < 4 /\ inc = spx_n %/ 8 /\ 0 <= k <= inc /\ (forall l', 0 <= l' < l => forall i, 0 <= i < spx_n => out.[l' * spx_n + i] = (st.[i %/ 8] \bits64 l') \bits8 (i %% 8))
         /\ forall i, 0 <= i < 8 * k => out.[l * spx_n + i] = (st.[i %/ 8] \bits64 l) \bits8 (i %% 8)).                                                                                                                                                                                                                                      (* lane l: words 0 .. k - 1 copied *)
  + auto => &hr [[hp [hP [hl [hinc [hk [hprev hcur]]]]]] hc].                                                                                                                                                                                                                                                                                (* one more word *)
    rewrite (x4_read_lane st{hr} k{hr} l{hr}) 1,2:/#.                                                                                                                                                                                                                                                                                        (* the read: lane l of word k *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                   (* the precondition is unchanged *)
    split; first exact hP.                                                                                                                                                                                                                                                                                                                   (* the permuted state is unchanged *)
    split; first exact hl.                                                                                                                                                                                                                                                                                                                   (* l is unchanged *)
    split; first exact hinc.                                                                                                                                                                                                                                                                                                                 (* inc is unchanged *)
    split; first smt().                                                                                                                                                                                                                                                                                                                      (* 0 <= k + 1 <= inc *)
    split.                                                                                                                                                                                                                                                                                                                                   (* the earlier lanes, then lane l *)
    + move=> l' hl' i hi.                                                                                                                                                                                                                                                                                                                    (* byte i of an earlier lane l' *)
      rewrite out_store 1..3:/#.                                                                                                                                                                                                                                                                                                             (* the store is in lane l ... *)
      rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                      (* ... not in lane l' *)
      exact (hprev l' hl' i hi).                                                                                                                                                                                                                                                                                                             (* unchanged *)
    move=> i hi.                                                                                                                                                                                                                                                                                                                             (* byte i of lane l *)
    rewrite out_store 1..3:/#.                                                                                                                                                                                                                                                                                                               (* the store at bytes 8k .. 8k + 7 of lane l *)
    case: (i < 8 * k{hr}) => hik.                                                                                                                                                                                                                                                                                                            (* an earlier byte? *)
    + rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                      (* not stored to now ... *)
      by apply hcur => /#.                                                                                                                                                                                                                                                                                                                   (* ... and unchanged *)
    rewrite ifT 1:/#.                                                                                                                                                                                                                                                                                                                        (* a stored byte *)
    have e1 : i %/ 8 = k{hr} by smt().                                                                                                                                                                                                                                                                                                       (* of word k ... *)
    have e2 : l{hr} * spx_n + i - (l{hr} * spx_n + 8 * k{hr}) = i %% 8 by smt().                                                                                                                                                                                                                                                             (* ... byte i mod 8 *)
    by rewrite e1 e2.                                                                                                                                                                                                                                                                                                                        (* the same byte *)
  auto => &hr [[hp [hP [hl hprev]]] hc].                                                                                                                                                                                                                                                                                                     (* lane l: entry and exit of the inner loop *)
  split.                                                                                                                                                                                                                                                                                                                                     (* entry, then exit *)
  + do! (split; first smt()).                                                                                                                                                                                                                                                                                                                (* the invariant on entry *)
    smt().                                                                                                                                                                                                                                                                                                                                   (* no byte of lane l copied yet *)
  move=> k0 out0 hc' [hp' [hP' [hl' [hinc [hk [hprev' hcur]]]]]].                                                                                                                                                                                                                                                                            (* on exit: k0 = n/8 *)
  split; first exact hp'.                                                                                                                                                                                                                                                                                                                    (* the precondition holds *)
  split; first exact hP'.                                                                                                                                                                                                                                                                                                                    (* the permuted state is unchanged *)
  split; first smt().                                                                                                                                                                                                                                                                                                                        (* 0 <= l + 1 <= 4 *)
  move=> l' hl'' i hi.                                                                                                                                                                                                                                                                                                                       (* byte i of lane l' <= l *)
  case: (l' = l{hr}) => [->|hne].                                                                                                                                                                                                                                                                                                            (* lane l, or an earlier one *)
  + by apply hcur; smt().                                                                                                                                                                                                                                                                                                                    (* lane l: all n bytes copied *)
  by apply hprev'; smt().                                                                                                                                                                                                                                                                                                                    (* an earlier lane: unchanged *)
auto => &hr [hp hP].                                                                                                                                                                                                                                                                                                                         (* the output loops: entry and exit *)
split; first smt().                                                                                                                                                                                                                                                                                                                          (* on entry: no lane copied yet *)
move=> l0 out0 hc [hp' [hP' [hl hall]]].                                                                                                                                                                                                                                                                                                     (* on exit: all four lanes copied *)
move=> l hl'.                                                                                                                                                                                                                                                                                                                                (* lane l *)
case: hp' => hin [hpk [ha hw]].                                                                                                                                                                                                                                                                                                              (* the unchanged inputs *)
rewrite -hin -hpk -ha -hw.                                                                                                                                                                                                                                                                                                                   (* in terms of the procedure's variables *)
rewrite H_shake -shake_squeeze.                                                                                                                                                                                                                                                                                                              (* H is the squeeze of the absorbed block of lane l *)
apply (eq_from_nth W8.zero).                                                                                                                                                                                                                                                                                                                 (* compare the bytes ... *)
+ by rewrite size_mkseq size_SQUEEZE1600 //; smt().                                                                                                                                                                                                                                                                                          (* ... both n of them ... *)
move=> i; rewrite size_mkseq => hi.                                                                                                                                                                                                                                                                                                          (* ... one by one: byte i *)
rewrite nth_mkseq 1:/# /=.                                                                                                                                                                                                                                                                                                                   (* byte l n + i of out *)
rewrite squeeze_byte_n 1:/#.                                                                                                                                                                                                                                                                                                                 (* byte i of the squeeze: byte i mod 8 of word i / 8 *)
rewrite (hall l _ i _) 1,2:/#.                                                                                                                                                                                                                                                                                                               (* the loops copied lane l of the permuted state *)
rewrite -(hP' l hl').                                                                                                                                                                                                                                                                                                                        (* which is Keccak-f of the block of lane l *)
by rewrite st4x_getiE 1,2:/#.                                                                                                                                                                                                                                                                                                                (* lane l of word i / 8 *)
qed.

(* Here we prove the overall statement: thash_x4_2n____thash_x4 terminates
   and its output is correct w.r.t. the specification. *)
lemma thash_x4_2n____thash_x4_ph (_in : W8.t Array_lanes2_bytes.t) (_pk : W8.t Array_spx_n.t) (_a _w : W32.t Array8.t) :
  phoare [M.thash_x4_2n____thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = H p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane _a _w l)) (x4_in2 _in l)] = 1%r.
proof.
by conseq thash_x4_2n____thash_x4_ll (thash_x4_2n____thash_x4_correct _in _pk _a _w). (* combine termination and correctness *)
qed.

(* Here we prove that if thash_x4_2n__thash_x4 terminates, its output is
   correct: H of FIPS 205 in every lane, as for thash_x4_2n____thash_x4,
   which it calls. *)
lemma thash_x4_2n__thash_x4_correct (_in : W8.t Array_lanes2_bytes.t) (_pk : W8.t Array_spx_n.t) (_a _w : W32.t Array8.t) :
  hoare [M.thash_x4_2n__thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = H p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane _a _w l)) (x4_in2 _in l)].
proof.
proc.                                                         (* replace the procedure by its body *)
ecall (thash_x4_2n____thash_x4_correct in_0 pkseed adrs w67). (* the call computes H in every lane *)
by auto.                                                      (* the arguments are the inputs *)
qed.

(* Here we prove the overall statement: thash_x4_2n__thash_x4 terminates
   and its output is correct w.r.t. the specification. *)
lemma thash_x4_2n__thash_x4_ph (_in : W8.t Array_lanes2_bytes.t) (_pk : W8.t Array_spx_n.t) (_a _w : W32.t Array8.t) :
  phoare [M.thash_x4_2n__thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = H p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane _a _w l)) (x4_in2 _in l)] = 1%r.
proof.
by conseq thash_x4_2n__thash_x4_ll (thash_x4_2n__thash_x4_correct _in _pk _a _w). (* combine termination and correctness *)
qed.

(* ------------------------------------------------------------------ *)
(* thash_x4_n_kp: four F at once, with per-lane key pair addresses     *)

(* The input lane l hashes with per-lane key pair addresses (KP = 1):
   PK.seed || ADRS_l || M_l. *)
op x4_input_kp (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (l : int) : W8.t list =
  Array_spx_n.to_list pk ++ adrs_bytes (adrs_lane_kp a w67 l) ++ x4_in inp l.

(* The input of a lane has 2n + 32 bytes. *)
lemma size_x4_input_kp (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (l : int) :
  size (x4_input_kp pk a w67 inp l) = 2 * spx_n + 32.
proof.
rewrite /x4_input_kp /x4_in !size_cat Array_spx_n.size_to_list size_adrs_bytes size_mkseq. (* n, 32 and n bytes *)
smt(ge0_spx_n).                                                                            (* max 0 n = n *)
qed.

(* Byte i of the padded block of lane l: PK.seed, ADRS_l, M_l, then the
   padding. *)
lemma blockbyte_x4_kp (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (l i : int) :
  0 <= i =>
  blockbyte (x4_input_kp pk a w67 inp l) i
  = if i < spx_n then pk.[i]
    else if i < spx_n + 32 then nth W8.zero (adrs_bytes (adrs_lane_kp a w67 l)) (i - spx_n)
    else if i < 2 * spx_n + 32 then inp.[l * spx_n + (i - spx_n - 32)]
    else if i = 2 * spx_n + 32 then W8.of_int 31
    else if i = 135 then W8.of_int 128
    else W8.zero.
proof.
move=> hi.                                                   (* a byte position *)
have hn := spx_n_bounds.                                     (* n is 16, 24 or 32 *)
rewrite /blockbyte size_x4_input_kp /x4_input_kp -!catA.     (* PK.seed ++ (ADRS_l ++ M_l), then the padding *)
case: (i < 2 * spx_n + 32) => h3.                            (* in the input, or in the padding? *)
- rewrite !nth_cat Array_spx_n.size_to_list size_adrs_bytes. (* in PK.seed, ADRS_l or M_l? *)
  have -> : max 0 spx_n = spx_n by smt().                    (* PK.seed has n bytes *)
  case: (i < spx_n) => h1.                                   (* in PK.seed, or after it? *)
  + by rewrite nth_to_list_n /#.                             (* in PK.seed *)
  case: (i - spx_n < 32) => h2.                              (* in ADRS_l, or after it? *)
  + smt().                                                   (* in ADRS_l *)
  rewrite /x4_in nth_mkseq 1:/# /=.                          (* in M_l *)
  smt().                                                     (* the same byte of the input *)
smt().                                                       (* in the padding: the same on both sides *)
qed.

(* The block lane l absorbs, before the permutation: PK.seed || ADRS_l ||
   M_l with the SHAKE padding. *)
op x4_block_kp (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (l : int) : W64.t Array25.t =
  ABSORB1600 (W8.of_int 31) 136 (x4_input_kp pk a w67 inp l).

(* Byte b of word k of the block of lane l is byte 8k + b of its padded
   input. *)
lemma x4_block_kp_byte (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (l k b : int) :
  0 <= k < 25 => 0 <= b < 8 =>
  (x4_block_kp pk a w67 inp l).[k] \bits8 b = blockbyte (x4_input_kp pk a w67 inp l) (8 * k + b).
proof.
move=> hk hb.                       (* a word and a byte in it *)
rewrite /x4_block_kp block_byte //. (* one block *)
rewrite size_x4_input_kp.           (* of 2n + 32 bytes ... *)
smt(spx_n_bounds).                  (* ... which is below 135 *)
qed.

(* Lane l of the PK.seed word k (k < n/8): broadcast, it is word k of the
   block. *)
lemma x4_wordkp_pk (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (k l : int) :
  0 <= k < spx_n %/ 8 => 0 <= l < 4 =>
  VPBROADCAST_4u64 (get64_direct (WArray_spx_n.init8 (fun i => pk.[i])) (8 * k)) \bits64 l
  = (x4_block_kp pk a w67 inp l).[k].
proof.
move=> hk hl.                                                     (* a word of PK.seed and a lane *)
have hn := spx_n_bounds.                                          (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                            (* n is a multiple of 8 *)
rewrite VPBROADCAST_4u64_bits64 //.                               (* every lane holds the word *)
apply W8u8.wordP => b hb.                                         (* compare byte by byte: byte b *)
rewrite x4_block_kp_byte 1:/# // blockbyte_x4_kp 1:/#.            (* byte 8k + b of the block ... *)
rewrite ifT 1:/#.                                                 (* ... is in PK.seed *)
rewrite WArray_spx_n.get64E W8u8.pack8bE // W8u8.Pack.initiE //=. (* byte 8k + b of the read ... *)
by rewrite /WArray_spx_n.init8 WArray_spx_n.initiE 1:/#.          (* ... is byte 8k + b of PK.seed *)
qed.

(* The shared ADRS word j (j < 2, ADRS words 2j, 2j + 1), byte swapped:
   it is word n/8 + j of the block of every lane. *)
lemma x4_wordkp_adrs (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (j l : int) :
  0 <= j < 2 => 0 <= l < 4 =>
  VPSHUFB_256 (get256_direct (WArray32.init32 (fun i => a.[i])) 0) thash_x4_n__THASH_X4_BSWAP32 \bits64 j
  = (x4_block_kp pk a w67 inp l).[spx_n %/ 8 + j].
proof.
move=> hj hl.                                          (* a shared ADRS word and a lane *)
have hn := spx_n_bounds.                               (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                 (* n is a multiple of 8 *)
apply W8u8.wordP => b hb.                              (* compare byte by byte: byte b *)
rewrite (adrs_shared_byte_kp a w67 j l b) //.          (* byte 8j + b of ADRS_l *)
rewrite x4_block_kp_byte 1:/# // blockbyte_x4_kp 1:/#. (* byte n + 8j + b of the block ... *)
rewrite ifF 1:/# ifT 1:/#.                             (* ... is in ADRS_l *)
congr.                                                 (* at the same position *)
smt().                                                 (* n + 8j + b - n = 8j + b *)
qed.

(* The blended ADRS word (KP = 1): ADRS word 4, shared, and the lane's key
   pair address as word 5. Lane l of it is word n/8 + 2 of the block of
   lane l. *)
lemma x4_wordkp_blend (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (l : int) :
  0 <= l < 4 =>
  VPBLEND_8u32
    (VPERMQ (VPSHUFB_256 (get256_direct (WArray32.init32 (fun k => a.[k])) 0) thash_x4_n__THASH_X4_BSWAP32) (W8.of_int 170))
    (VPSHUFB_256 (VPBROADCAST_2u128 (get128_direct (WArray48.init32 (fun k => w67.[k])) 32)) thash_x4_n__THASH_X4_KP)
    (W8.of_int 170) \bits64 l
  = (x4_block_kp pk a w67 inp l).[spx_n %/ 8 + 2].
proof.
move=> hl.                                             (* a lane *)
have hn := spx_n_bounds.                               (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                 (* n is a multiple of 8 *)
apply W8u8.wordP => b hb.                              (* compare byte by byte: byte b *)
rewrite (adrs_kp_byte a w67 l b) //.                   (* byte 16 + b of ADRS_l *)
rewrite x4_block_kp_byte 1:/# // blockbyte_x4_kp 1:/#. (* byte n + 16 + b of the block ... *)
rewrite ifF 1:/# ifT 1:/#.                             (* ... is in ADRS_l *)
congr.                                                 (* at the same position *)
smt().                                                 (* n + 16 + b - n = 16 + b *)
qed.

(* The per-lane ADRS word (ADRS words 6 and 7 of each lane, from w67),
   byte swapped: lane l of it is word n/8 + 3 of the block of lane l. *)
lemma x4_wordkp_w67 (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (l : int) :
  0 <= l < 4 =>
  VPSHUFB_256 (get256_direct (WArray48.init32 (fun i => w67.[i])) 0) thash_x4_n__THASH_X4_BSWAP32 \bits64 l
  = (x4_block_kp pk a w67 inp l).[spx_n %/ 8 + 3].
proof.
move=> hl.                                             (* a lane *)
have hn := spx_n_bounds.                               (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                 (* n is a multiple of 8 *)
apply W8u8.wordP => b hb.                              (* compare byte by byte: byte b *)
rewrite (adrs_lane_byte_kp a w67 l b) //.              (* byte 24 + b of ADRS_l *)
rewrite x4_block_kp_byte 1:/# // blockbyte_x4_kp 1:/#. (* byte n + 24 + b of the block ... *)
rewrite ifF 1:/# ifT 1:/#.                             (* ... is in ADRS_l *)
congr.                                                 (* at the same position *)
smt().                                                 (* n + 24 + b - n = 24 + b *)
qed.

(* Word k of M_l (k < n/8), read from the input at l n + 8k: it is word
   n/8 + 4 + k of the block of lane l. *)
lemma x4_wordkp_in (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (k l : int) :
  0 <= k < spx_n %/ 8 => 0 <= l < 4 =>
  WArray_sk_bytes.get64_direct (WArray_sk_bytes.init8 (fun i => inp.[i])) (l * spx_n + 8 * k)
  = (x4_block_kp pk a w67 inp l).[spx_n %/ 8 + 4 + k].
proof.
move=> hk hl.                                                        (* a word of M_l and a lane *)
have hn := spx_n_bounds.                                             (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                               (* n is a multiple of 8 *)
apply W8u8.wordP => b hb.                                            (* compare byte by byte: byte b *)
rewrite x4_block_kp_byte 1:/# // blockbyte_x4_kp 1:/#.               (* byte n + 32 + 8k + b of the block ... *)
rewrite ifF 1:/# ifF 1:/# ifT 1:/#.                                  (* ... is in M_l *)
rewrite WArray_sk_bytes.get64E W8u8.pack8bE // W8u8.Pack.initiE //=. (* byte b of the read ... *)
rewrite /WArray_sk_bytes.init8 WArray_sk_bytes.initiE 1:/# /=.       (* ... is an input byte *)
congr.                                                               (* at the same position *)
smt().                                                               (* l n + 8k + b *)
qed.

(* The padding word (2n + 32)/8 of every lane is 0x1F. *)
lemma x4_wordkp_pad (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (l : int) :
  (x4_block_kp pk a w67 inp l).[(spx_n + 32 + spx_n) %/ 8] = W64.of_int 31.
proof.
have hn := spx_n_bounds.                                                      (* n is 16, 24 or 32 *)
have hp : (spx_n + 32 + spx_n) %/ 8 * 8 = 2 * spx_n + 32 by smt(spx_n_cases). (* the input ends at a word boundary *)
apply W8u8.wordP => b hb.                                                     (* compare byte by byte: byte b *)
rewrite x4_block_kp_byte 1:/# // blockbyte_x4_kp 1:/#.                        (* byte 2n + 32 + b of the block *)
rewrite w64_1F_byte //.                                                       (* 0x1F, then zeros *)
case: (b = 0) => hb0.                                                         (* the first byte? *)
+ smt().                                                                      (* byte 0: the 0x1F right after the input *)
smt().                                                                        (* then zeros *)
qed.

(* Word 16 of every lane holds the rate bit: 0x80 in its last byte. *)
lemma x4_wordkp_rate (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (l : int) :
  (x4_block_kp pk a w67 inp l).[16] = W64.of_int 9223372036854775808.
proof.
have hn := spx_n_bounds.                          (* n is 16, 24 or 32 *)
apply W8u8.wordP => b hb.                         (* compare byte by byte: byte b *)
rewrite x4_block_kp_byte // blockbyte_x4_kp 1:/#. (* byte 128 + b of the block *)
rewrite w64_80_byte //.                           (* zeros, then 0x80 *)
case: (b = 7) => hb7.                             (* the last byte? *)
+ by rewrite hb7 /= !ifF /#.                      (* byte 135: the rate bit *)
by rewrite !ifF /#.                               (* zeros *)
qed.

(* The other words, after the padding word and apart from word 16, are
   zero. *)
lemma x4_wordkp_zero (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (k l : int) :
  (spx_n + 32 + spx_n) %/ 8 < k < 25 => k <> 16 =>
  (x4_block_kp pk a w67 inp l).[k] = W64.zero.
proof.
move=> hk h16.                                                                (* a word after the padding word, not word 16 *)
have hn := spx_n_bounds.                                                      (* n is 16, 24 or 32 *)
have hp : (spx_n + 32 + spx_n) %/ 8 * 8 = 2 * spx_n + 32 by smt(spx_n_cases). (* the input ends at a word boundary *)
apply W8u8.wordP => b hb.                                                     (* compare byte by byte: byte b *)
rewrite x4_block_kp_byte 1:/# // blockbyte_x4_kp 1:/#.                        (* byte 8k + b of the block *)
rewrite w64_0_byte //.                                                        (* zeros *)
by rewrite !ifF /#.                                                           (* past the input and the 0x1F, not byte 135 *)
qed.

(* The four-way state holds the blocks of the four lanes in its words
   0 .. K-1: lane l of word k is word k of the block of lane l. *)
op x4_built_kp (st : W256.t Array25.t) (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t)
            (inp : W8.t Array_sk_bytes.t) (K : int) : bool =
  forall k, 0 <= k < K => forall l, 0 <= l < 4 => st.[k] \bits64 l = (x4_block_kp pk a w67 inp l).[k].

(* Here we prove that if thash_x4_n_kp____thash_x4 terminates, its output is
   correct: lane l of out is F of FIPS 205 on PK.seed, ADRS_l and M_l. *)
lemma thash_x4_n_kp____thash_x4_correct (_in : W8.t Array_sk_bytes.t) (_pk : W8.t Array_spx_n.t) (_a : W32.t Array8.t) (_w : W32.t Array12.t) :
  hoare [M.thash_x4_n_kp____thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = F p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane_kp _a _w l)) (x4_in _in l)].
proof.
proc.                                                                                                                                                                                                                                                                                                                                          (* replace the procedure by its body *)
have hn := spx_n_bounds.                                                                                                                                                                                                                                                                                                                       (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                                                                                                                                                                                                                                                                                                         (* n is a multiple of 8 *)
seq 4 : (#pre /\ x4_built_kp st pkseed adrs w67 in_0 (spx_n %/ 8)).                                                                                                                                                                                                                                                                            (* after the PK.seed loop: words 0 .. n/8 - 1 built *)
+ while (#pre /\ inc = spx_n %/ 8 /\ 0 <= k <= inc /\ x4_built_kp st pkseed adrs w67 in_0 k).                                                                                                                                                                                                                                                  (* invariant: words 0 .. k - 1 built *)
  + auto => &hr [[hp [hinc [hk hb]]] hc].                                                                                                                                                                                                                                                                                                      (* one more word *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                     (* the precondition is unchanged *)
    split; first exact hinc.                                                                                                                                                                                                                                                                                                                   (* inc is unchanged *)
    split; first smt().                                                                                                                                                                                                                                                                                                                        (* k + 1 <= 25 *)
    move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                        (* word k', lane l *)
    rewrite Array25.get_setE 1:/#.                                                                                                                                                                                                                                                                                                             (* word k was just written *)
    case: (k' = k{hr}) => [->|hne] /=.                                                                                                                                                                                                                                                                                                         (* the new word or an earlier one *)
    + by apply (x4_wordkp_pk pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} l) => /#.                                                                                                                                                                                                                                                              (* the broadcast PK.seed word *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                         (* ... is unchanged *)
  auto => &hr hp.                                                                                                                                                                                                                                                                                                                              (* the loop entry and exit *)
  split; first smt().                                                                                                                                                                                                                                                                                                                          (* on entry: no word built yet *)
  move=> k0 st0 hc [hp' [hinc [hk hb]]].                                                                                                                                                                                                                                                                                                       (* on exit: the invariant, k0 >= n/8 *)
  have e : k0 = spx_n %/ 8 by smt().                                                                                                                                                                                                                                                                                                           (* so k0 = n/8 *)
  by rewrite -e.                                                                                                                                                                                                                                                                                                                               (* words 0 .. n/8 - 1 built *)
seq 12 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ x4_built_kp st pkseed adrs w67 in_0 (spx_n %/ 8 + 4)).                                                                                                                                                                                                                      (* after ADRS: words n/8 .. n/8 + 3 built too *)
+ rcondt 8; first by auto.                                                                                                                                                                                                                                                                                                                     (* KP = 1: the per-lane key pair addresses *)
  auto => &hr [hp hb].                                                                                                                                                                                                                                                                                                                         (* the loop entry and exit *)
  have e4 : 2 ^ 2 = 4 by rewrite expr2.                                                                                                                                                                                                                                                                                                        (* the VPERMQ immediates ... *)
  rewrite e4 /=.                                                                                                                                                                                                                                                                                                                               (* ... are 0, 85 and 170 *)
  split; first exact hp.                                                                                                                                                                                                                                                                                                                       (* the precondition is unchanged *)
  move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                          (* word k', lane l *)
  rewrite !Array25.get_setE 1..4:/#.                                                                                                                                                                                                                                                                                                           (* the four words just written *)
  case: (k' = spx_n %/ 8 + 3) => h3 /=.                                                                                                                                                                                                                                                                                                        (* ADRS words 6 and 7 of each lane? *)
  + rewrite h3.                                                                                                                                                                                                                                                                                                                                (* word n/8 + 3 *)
    exact (x4_wordkp_w67 pkseed{hr} adrs{hr} w67{hr} in_0{hr} l hl).                                                                                                                                                                                                                                                                           (* is lane l's pair from w67 *)
  case: (k' = spx_n %/ 8 + 2) => h2 /=.                                                                                                                                                                                                                                                                                                        (* ADRS word 4 and the key pair address? *)
  + rewrite h2.                                                                                                                                                                                                                                                                                                                                (* word n/8 + 2 *)
    exact (x4_wordkp_blend pkseed{hr} adrs{hr} w67{hr} in_0{hr} l hl).                                                                                                                                                                                                                                                                         (* the blend of ADRS word 4 and the key pair address *)
  case: (k' = spx_n %/ 8 + 1) => h1 /=.                                                                                                                                                                                                                                                                                                        (* ADRS words 2 and 3? *)
  + rewrite h1 vpermq1_lane //.                                                                                                                                                                                                                                                                                                                (* broadcast shared word 1 *)
    by rewrite (x4_wordkp_adrs pkseed{hr} adrs{hr} w67{hr} in_0{hr} 1 l).                                                                                                                                                                                                                                                                      (* is block word n/8 + 1 *)
  case: (k' = spx_n %/ 8) => h0 /=.                                                                                                                                                                                                                                                                                                            (* ADRS words 0 and 1? *)
  + rewrite h0 vpermq0_lane //.                                                                                                                                                                                                                                                                                                                (* broadcast shared word 0 *)
    by rewrite -(x4_wordkp_adrs pkseed{hr} adrs{hr} w67{hr} in_0{hr} 0 l).                                                                                                                                                                                                                                                                     (* is block word n/8 *)
  by apply hb => /#.                                                                                                                                                                                                                                                                                                                           (* an earlier word is unchanged *)
seq 3 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ x4_built_kp st pkseed adrs w67 in_0 (spx_n %/ 8 + 4 + spx_n %/ 8)).                                                                                                                                                                                                          (* after the M loop: words up to 2n/8 + 3 built *)
+ while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ inc = spx_n %/ 8 /\ 0 <= k <= inc /\ x4_built_kp st pkseed adrs w67 in_0 (spx_n %/ 8 + 4 + k)).
  + auto => &hr [[hp [hinc [hk hb]]] hc].                                                                                                                                                                                                                                                                                                      (* one more word *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                     (* the precondition is unchanged *)
    split; first exact hinc.                                                                                                                                                                                                                                                                                                                   (* inc is unchanged *)
    split; first smt().                                                                                                                                                                                                                                                                                                                        (* k + 1 <= 25 *)
    move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                        (* word k', lane l *)
    rewrite Array25.get_setE 1:/#.                                                                                                                                                                                                                                                                                                             (* word k was just written *)
    case: (k' = spx_n %/ 8 + 4 + k{hr}) => hk3 /=.                                                                                                                                                                                                                                                                                             (* the new word or an earlier one *)
    + rewrite hk3 transpose_lane //.                                                                                                                                                                                                                                                                                                           (* lane l of the transpose is input word t_l *)
      have : l = 0 \/ l = 1 \/ l = 2 \/ l = 3 by smt().                                                                                                                                                                                                                                                                                        (* one of the four lanes *)
      case=> [->|[->|[->|->]]] /=.                                                                                                                                                                                                                                                                                                             (* one goal per lane *)
      + by rewrite -(x4_wordkp_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 0) 1:/#.                                                                                                                                                                                                                                                          (* lane 0: M_0 word k *)
      + by rewrite -(x4_wordkp_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 1) 1:/#.                                                                                                                                                                                                                                                          (* lane 1: M_1 word k *)
      + by rewrite -(x4_wordkp_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 2) 1:/#.                                                                                                                                                                                                                                                          (* lane 2: M_2 word k *)
      by rewrite -(x4_wordkp_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 3) 1:/#.                                                                                                                                                                                                                                                            (* lane 3: M_3 word k *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                         (* ... is unchanged *)
  auto => &hr [hp hb].                                                                                                                                                                                                                                                                                                                         (* the loop entry and exit *)
  split; first smt().                                                                                                                                                                                                                                                                                                                          (* on entry: no word built yet *)
  move=> k0 st0 hc [hp' [hinc [hk hb']]].                                                                                                                                                                                                                                                                                                      (* on exit: the invariant, k0 >= n/8 *)
  have e : k0 = spx_n %/ 8 by smt().                                                                                                                                                                                                                                                                                                           (* so k0 = n/8 *)
  split; first exact hp'.                                                                                                                                                                                                                                                                                                                      (* the precondition holds *)
  by move: hb'; rewrite e.                                                                                                                                                                                                                                                                                                                     (* words 0 .. 2n/8 + 3 built *)
seq 4 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ x4_built_kp st pkseed adrs w67 in_0 25).                                                                                                                                                                                                                                     (* after the padding and the zero fill: all 25 words built *)
+ rcondf 1; first by auto => &hr _; smt(spx_n_cases).                                                                                                                                                                                                                                                                                          (* the 0x1F is never in word 16: the separate rate-bit word *)
  while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ v = W256.zero /\ (spx_n + 32 + spx_n) %/ 8 + 1 <= k <= 25
         /\ forall k', 0 <= k' < 25 => (k' < k \/ k' = 16) => forall l, 0 <= l < 4 => st.[k'] \bits64 l = (x4_block_kp pkseed adrs w67 in_0 l).[k']).
  + auto => &hr [[hp [hv [hk hb]]] hc].                                                                                                                                                                                                                                                                                                        (* one more word *)
    case: (k{hr} = 16) => h16.                                                                                                                                                                                                                                                                                                                 (* word 16 is skipped *)
    + rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                        (* word 16: nothing written *)
      split; first exact hp.                                                                                                                                                                                                                                                                                                                   (* the precondition is unchanged *)
      split; first exact hv.                                                                                                                                                                                                                                                                                                                   (* v is still zero *)
      split; first smt().                                                                                                                                                                                                                                                                                                                      (* k + 1 <= 25 *)
      move=> k' hk' hor l hl.                                                                                                                                                                                                                                                                                                                  (* word k', lane l *)
      by apply hb => /#.                                                                                                                                                                                                                                                                                                                       (* word 16 was built before the loop *)
    rewrite ifT 1:/#.                                                                                                                                                                                                                                                                                                                          (* another word: zero written *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                     (* the precondition is unchanged *)
    split; first exact hv.                                                                                                                                                                                                                                                                                                                     (* v is still zero *)
    split; first smt().                                                                                                                                                                                                                                                                                                                        (* k + 1 <= 25 *)
    move=> k' hk' hor l hl.                                                                                                                                                                                                                                                                                                                    (* word k', lane l *)
    rewrite Array25.get_setE 1:/#.                                                                                                                                                                                                                                                                                                             (* word k was just written *)
    case: (k' = k{hr}) => hkk /=.                                                                                                                                                                                                                                                                                                              (* the new word or an earlier one *)
    + rewrite hv zero_lane // hkk.                                                                                                                                                                                                                                                                                                             (* zero in every lane ... *)
      by rewrite (x4_wordkp_zero pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} l) 1:/#.                                                                                                                                                                                                                                                           (* ... as the block word *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                         (* ... is unchanged *)
  auto => &hr [hp hb].                                                                                                                                                                                                                                                                                                                         (* the loop entry and exit *)
  have hs : (spx_n + 32 + spx_n) %/ 8 = spx_n %/ 8 + 4 + spx_n %/ 8 by smt(spx_n_cases).                                                                                                                                                                                                                                                       (* the padding word follows M *)
  split.                                                                                                                                                                                                                                                                                                                                       (* entry, then exit *)
  + split; first exact hp.                                                                                                                                                                                                                                                                                                                     (* the precondition holds *)
    split; first done.                                                                                                                                                                                                                                                                                                                         (* v is zero *)
    split; first smt().                                                                                                                                                                                                                                                                                                                        (* k + 1 <= 25 *)
    move=> k' hk' hor l hl.                                                                                                                                                                                                                                                                                                                    (* word k', lane l *)
    rewrite !Array25.get_setE 1,2:/#.                                                                                                                                                                                                                                                                                                          (* the 0x1F and rate-bit words just written *)
    case: (k' = 16) => h16 /=.                                                                                                                                                                                                                                                                                                                 (* word 16? *)
    + by rewrite h16 pad80_lane // x4_wordkp_rate.                                                                                                                                                                                                                                                                                             (* the rate bit 0x80 *)
    case: (k' = (spx_n + 32 + spx_n) %/ 8) => hp1 /=.                                                                                                                                                                                                                                                                                          (* the padding word? *)
    + by rewrite ifF 1:/# hp1 pad1F_lane // x4_wordkp_pad.                                                                                                                                                                                                                                                                                     (* the 0x1F *)
    rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                          (* an earlier word ... *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                         (* ... is unchanged *)
  move=> k0 st0 hc [hp' [hv [hk hb']]].                                                                                                                                                                                                                                                                                                        (* on exit: k0 >= 25 *)
  split; first exact hp'.                                                                                                                                                                                                                                                                                                                      (* the precondition holds *)
  move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                          (* word k', lane l *)
  by apply hb' => /#.                                                                                                                                                                                                                                                                                                                          (* all 25 words built *)
seq 1 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ (forall l, 0 <= l < 4 => st4x_get st l = keccak_f1600_op (x4_block_kp pkseed adrs w67 in_0 l))).                                                                                                                                                                             (* the four-way permutation: Keccak-f on every lane *)
+ ecall (_keccakf1600_avx2x4_correct st).                                                                                                                                                                                                                                                                                                      (* the permutation of every lane *)
  skip => &hr [hp hb] st' ->.                                                                                                                                                                                                                                                                                                                  (* the built state, its permutation *)
  split; first exact hp.                                                                                                                                                                                                                                                                                                                       (* the precondition is unchanged *)
  move=> l hl.                                                                                                                                                                                                                                                                                                                                 (* lane l *)
  rewrite st4x_get_map //.                                                                                                                                                                                                                                                                                                                     (* lane l of the result is Keccak-f of lane l ... *)
  congr.                                                                                                                                                                                                                                                                                                                                       (* ... of the built state, which is ... *)
  apply Array25.ext_eq => k hk.                                                                                                                                                                                                                                                                                                                (* word by word: word k *)
  rewrite st4x_getiE //.                                                                                                                                                                                                                                                                                                                       (* lane l of word k *)
  exact (hb k hk l hl).                                                                                                                                                                                                                                                                                                                        (* ... the block of lane l *)
while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ (forall l, 0 <= l < 4 => st4x_get st l = keccak_f1600_op (x4_block_kp pkseed adrs w67 in_0 l)) /\ 0 <= l <= 4 /\ (forall l', 0 <= l' < l => forall i, 0 <= i < spx_n => out.[l' * spx_n + i] = (st.[i %/ 8] \bits64 l') \bits8 (i %% 8))).                                     (* the output: lanes 0 .. l - 1 copied *)
+ wp.                                                                                                                                                                                                                                                                                                                                          (* inc and k *)
  while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ (forall l, 0 <= l < 4 => st4x_get st l = keccak_f1600_op (x4_block_kp pkseed adrs w67 in_0 l)) /\ 0 <= l < 4 /\ inc = spx_n %/ 8 /\ 0 <= k <= inc /\ (forall l', 0 <= l' < l => forall i, 0 <= i < spx_n => out.[l' * spx_n + i] = (st.[i %/ 8] \bits64 l') \bits8 (i %% 8))
         /\ forall i, 0 <= i < 8 * k => out.[l * spx_n + i] = (st.[i %/ 8] \bits64 l) \bits8 (i %% 8)).                                                                                                                                                                                                                                        (* lane l: words 0 .. k - 1 copied *)
  + auto => &hr [[hp [hP [hl [hinc [hk [hprev hcur]]]]]] hc].                                                                                                                                                                                                                                                                                  (* one more word *)
    rewrite (x4_read_lane st{hr} k{hr} l{hr}) 1,2:/#.                                                                                                                                                                                                                                                                                          (* the read: lane l of word k *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                     (* the precondition is unchanged *)
    split; first exact hP.                                                                                                                                                                                                                                                                                                                     (* the permuted state is unchanged *)
    split; first exact hl.                                                                                                                                                                                                                                                                                                                     (* l is unchanged *)
    split; first exact hinc.                                                                                                                                                                                                                                                                                                                   (* inc is unchanged *)
    split; first smt().                                                                                                                                                                                                                                                                                                                        (* 0 <= k + 1 <= inc *)
    split.                                                                                                                                                                                                                                                                                                                                     (* the earlier lanes, then lane l *)
    + move=> l' hl' i hi.                                                                                                                                                                                                                                                                                                                      (* byte i of an earlier lane l' *)
      rewrite out_store 1..3:/#.                                                                                                                                                                                                                                                                                                               (* the store is in lane l ... *)
      rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                        (* ... not in lane l' *)
      exact (hprev l' hl' i hi).                                                                                                                                                                                                                                                                                                               (* unchanged *)
    move=> i hi.                                                                                                                                                                                                                                                                                                                               (* byte i of lane l *)
    rewrite out_store 1..3:/#.                                                                                                                                                                                                                                                                                                                 (* the store at bytes 8k .. 8k + 7 of lane l *)
    case: (i < 8 * k{hr}) => hik.                                                                                                                                                                                                                                                                                                              (* an earlier byte? *)
    + rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                        (* not stored to now ... *)
      by apply hcur => /#.                                                                                                                                                                                                                                                                                                                     (* ... and unchanged *)
    rewrite ifT 1:/#.                                                                                                                                                                                                                                                                                                                          (* a stored byte *)
    have e1 : i %/ 8 = k{hr} by smt().                                                                                                                                                                                                                                                                                                         (* of word k ... *)
    have e2 : l{hr} * spx_n + i - (l{hr} * spx_n + 8 * k{hr}) = i %% 8 by smt().                                                                                                                                                                                                                                                               (* ... byte i mod 8 *)
    by rewrite e1 e2.                                                                                                                                                                                                                                                                                                                          (* the same byte *)
  auto => &hr [[hp [hP [hl hprev]]] hc].                                                                                                                                                                                                                                                                                                       (* lane l: entry and exit of the inner loop *)
  split.                                                                                                                                                                                                                                                                                                                                       (* entry, then exit *)
  + do! (split; first smt()).                                                                                                                                                                                                                                                                                                                  (* the invariant on entry *)
    smt().                                                                                                                                                                                                                                                                                                                                     (* no byte of lane l copied yet *)
  move=> k0 out0 hc' [hp' [hP' [hl' [hinc [hk [hprev' hcur]]]]]].                                                                                                                                                                                                                                                                              (* on exit: k0 = n/8 *)
  split; first exact hp'.                                                                                                                                                                                                                                                                                                                      (* the precondition holds *)
  split; first exact hP'.                                                                                                                                                                                                                                                                                                                      (* the permuted state is unchanged *)
  split; first smt().                                                                                                                                                                                                                                                                                                                          (* 0 <= l + 1 <= 4 *)
  move=> l' hl'' i hi.                                                                                                                                                                                                                                                                                                                         (* byte i of lane l' <= l *)
  case: (l' = l{hr}) => [->|hne].                                                                                                                                                                                                                                                                                                              (* lane l, or an earlier one *)
  + by apply hcur; smt().                                                                                                                                                                                                                                                                                                                      (* lane l: all n bytes copied *)
  by apply hprev'; smt().                                                                                                                                                                                                                                                                                                                      (* an earlier lane: unchanged *)
auto => &hr [hp hP].                                                                                                                                                                                                                                                                                                                           (* the output loops: entry and exit *)
split; first smt().                                                                                                                                                                                                                                                                                                                            (* on entry: no lane copied yet *)
move=> l0 out0 hc [hp' [hP' [hl hall]]].                                                                                                                                                                                                                                                                                                       (* on exit: all four lanes copied *)
move=> l hl'.                                                                                                                                                                                                                                                                                                                                  (* lane l *)
case: hp' => hin [hpk [ha hw]].                                                                                                                                                                                                                                                                                                                (* the unchanged inputs *)
rewrite -hin -hpk -ha -hw.                                                                                                                                                                                                                                                                                                                     (* in terms of the procedure's variables *)
rewrite F_shake -shake_squeeze.                                                                                                                                                                                                                                                                                                                (* F is the squeeze of the absorbed block of lane l *)
apply (eq_from_nth W8.zero).                                                                                                                                                                                                                                                                                                                   (* compare the bytes ... *)
+ by rewrite size_mkseq size_SQUEEZE1600 //; smt().                                                                                                                                                                                                                                                                                            (* ... both n of them ... *)
move=> i; rewrite size_mkseq => hi.                                                                                                                                                                                                                                                                                                            (* ... one by one: byte i *)
rewrite nth_mkseq 1:/# /=.                                                                                                                                                                                                                                                                                                                     (* byte l n + i of out *)
rewrite squeeze_byte_n 1:/#.                                                                                                                                                                                                                                                                                                                   (* byte i of the squeeze: byte i mod 8 of word i / 8 *)
rewrite (hall l _ i _) 1,2:/#.                                                                                                                                                                                                                                                                                                                 (* the loops copied lane l of the permuted state *)
rewrite -(hP' l hl').                                                                                                                                                                                                                                                                                                                          (* which is Keccak-f of the block of lane l *)
by rewrite st4x_getiE 1,2:/#.                                                                                                                                                                                                                                                                                                                  (* lane l of word i / 8 *)
qed.

(* Here we prove the overall statement: thash_x4_n_kp____thash_x4 terminates
   and its output is correct w.r.t. the specification. *)
lemma thash_x4_n_kp____thash_x4_ph (_in : W8.t Array_sk_bytes.t) (_pk : W8.t Array_spx_n.t) (_a : W32.t Array8.t) (_w : W32.t Array12.t) :
  phoare [M.thash_x4_n_kp____thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = F p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane_kp _a _w l)) (x4_in _in l)] = 1%r.
proof.
by conseq thash_x4_n_kp____thash_x4_ll (thash_x4_n_kp____thash_x4_correct _in _pk _a _w). (* combine termination and correctness *)
qed.

(* Here we prove that if thash_x4_n_kp__thash_x4 terminates, its output is
   correct: F of FIPS 205 in every lane, as for thash_x4_n_kp____thash_x4,
   which it calls. *)
lemma thash_x4_n_kp__thash_x4_correct (_in : W8.t Array_sk_bytes.t) (_pk : W8.t Array_spx_n.t) (_a : W32.t Array8.t) (_w : W32.t Array12.t) :
  hoare [M.thash_x4_n_kp__thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = F p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane_kp _a _w l)) (x4_in _in l)].
proof.
proc.                                                           (* replace the procedure by its body *)
ecall (thash_x4_n_kp____thash_x4_correct in_0 pkseed adrs w67). (* the call computes F in every lane *)
by auto.                                                        (* the arguments are the inputs *)
qed.

(* Here we prove the overall statement: thash_x4_n_kp__thash_x4 terminates
   and its output is correct w.r.t. the specification. *)
lemma thash_x4_n_kp__thash_x4_ph (_in : W8.t Array_sk_bytes.t) (_pk : W8.t Array_spx_n.t) (_a : W32.t Array8.t) (_w : W32.t Array12.t) :
  phoare [M.thash_x4_n_kp__thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = F p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane_kp _a _w l)) (x4_in _in l)] = 1%r.
proof.
by conseq thash_x4_n_kp__thash_x4_ll (thash_x4_n_kp__thash_x4_correct _in _pk _a _w). (* combine termination and correctness *)
qed.


(* ------------------------------------------------------------------ *)
(* t_len_x4: four T_len at once                                       *)

(* t_len_x4 computes out_l = SHAKE256(PK.seed || ADRS_l || M_l, 8n) for
   the four lanes, where ADRS_l is ADRS with word 5 replaced by the lane's
   key pair address kp[l], and M_l is the lane's len n-byte WOTS+ public
   key. The input spans several blocks: the first is built directly in the
   four-way state, the middle ones are xored in, each followed by a
   permutation, and the last one is xored in with the SHAKE padding. *)

(* A 32-bit write at 32-bit position q of the four-way state (as bytes):
   it writes half q mod 2 of word q / 8 of lane (q / 2) mod 4. Byte b of
   word i of lane k is the written byte there, and unchanged elsewhere. *)
lemma st4x_set32_byte (st : W256.t Array25.t) (q : int) (v : W32.t) (k i b : int) :
  0 <= q < 200 => 0 <= k < 4 => 0 <= i < 25 => 0 <= b < 8 =>
  (st4x_get (Array25.init (WArray800.get256 (WArray800.set32_direct (WArray800.init256 (fun j => st.[j])) (4 * q) v))) k).[i] \bits8 b
  = if (q %/ 2) %% 4 = k /\ i = q %/ 8 /\ 4 * (q %% 2) <= b < 4 * (q %% 2) + 4
    then v \bits8 (b - 4 * (q %% 2))
    else (st4x_get st k).[i] \bits8 b.
proof.
move=> hq hk hi hb.                                                      (* a write, a lane, a word and a byte *)
rewrite !st4x_getiE //.                                                  (* lane k of word i, before and after *)
rewrite Array25.initiE //= !W256_bits64_bits8 //.                        (* byte 8k + b of 256-bit word i ... *)
rewrite WArray800.get256E W32u8.pack32bE 1:/# W32u8.Pack.initiE 1:/# /=. (* ... is byte 32 i + 8k + b of the state *)
rewrite WArray800.set32E WArray800.initiE 1:/# /=.                       (* inside the written 32 bits, or not *)
case: (4 * q <= 32 * i + (8 * k + b) < 4 * q + 4) => h.                  (* the written bytes? *)
+ rewrite ifT 1:/#.                                                      (* yes: byte b - 4 (q mod 2) of v *)
  by congr; smt().                                                       (* at the same position *)
rewrite ifF 1:/#.                                                        (* no: the old byte ... *)
rewrite WArray800.initiE 1:/# /=.                                        (* ... of the old state *)
by congr; smt().                                                         (* byte 8k + b of word i *)
qed.

(* len = 2n + 3: the WOTS+ public key has (2n + 3) n bytes, at least 560,
   so it fills the first block and more. *)
lemma spx_len_n : spx_len = 2 * spx_n + 3.
proof.
rewrite /spx_len /spx_len1. (* len = (8n + 3) / 4 + 3 *)
smt().                      (* (8n + 3) / 4 = 2n *)
qed.

(* Byte b of word k of the state of a byte list L (at most 200 bytes) is
   byte 8k + b of L, padded with zeros. *)
lemma bytes2state_byte (L : W8.t list) (k b : int) :
  size L <= 200 => 0 <= k < 25 => 0 <= b < 8 =>
  (bytes2state L).[k] \bits8 b = nth W8.zero L (8 * k + b).
proof.
move=> hL hk hb.                                               (* a list, a word and a byte *)
rewrite -bytes2stbytesP.                                       (* the state of the padded bytes of L *)
rewrite Array25.initiE //=.                                    (* word k, as bytes ... *)
rewrite WArray200.get64E W8u8.pack8bE // W8u8.Pack.initiE //=. (* ... byte b of it is byte 8k + b *)
by rewrite WArray200.get_of_list 1:/#.                         (* of the padded list *)
qed.

(* A 64-bit write at 64-bit position q of the four-way state: it writes
   word q / 4 of lane q mod 4. Byte b of word i of lane k is the written
   byte there, and unchanged elsewhere. *)
lemma st4x_set64_byte (st : W256.t Array25.t) (q : int) (v : W64.t) (k i b : int) :
  0 <= q < 100 => 0 <= k < 4 => 0 <= i < 25 => 0 <= b < 8 =>
  (st4x_get (Array25.init (WArray800.get256 (WArray800.set64_direct (WArray800.init256 (fun j => st.[j])) (8 * q) v))) k).[i] \bits8 b
  = if q %% 4 = k /\ i = q %/ 4 then v \bits8 b else (st4x_get st k).[i] \bits8 b.
proof.
move=> hq hk hi hb.                                                      (* a write, a lane, a word and a byte *)
rewrite !st4x_getiE //.                                                  (* lane k of word i, before and after *)
rewrite Array25.initiE //= !W256_bits64_bits8 //.                        (* byte 8k + b of 256-bit word i ... *)
rewrite WArray800.get256E W32u8.pack32bE 1:/# W32u8.Pack.initiE 1:/# /=. (* ... is byte 32 i + 8k + b of the state *)
rewrite WArray800.set64E WArray800.initiE 1:/# /=.                       (* inside the written 64 bits, or not *)
case: (8 * q <= 32 * i + (8 * k + b) < 8 * q + 8) => h.                  (* the written bytes? *)
+ rewrite ifT 1:/#.                                                      (* yes: byte b of v *)
  by congr; smt().                                                       (* at the same position *)
rewrite ifF 1:/#.                                                        (* no: the old byte ... *)
rewrite WArray800.initiE 1:/# /=.                                        (* ... of the old state *)
by congr; smt().                                                         (* byte 8k + b of word i *)
qed.

(* The four len n-byte WOTS+ public keys are an Array_wots_sig4: read it
   with .[_]. *)
import Array_wots_sig4.

(* M_l of t_len_x4: the len n bytes of lane l's WOTS+ public key. *)
op tlen_in (inp : W8.t Array_wots_sig4.t) (l : int) : W8.t list =
  mkseq (fun i => inp.[l * (spx_len * spx_n) + i]) (spx_len * spx_n).

(* ADRS_l of t_len_x4: ADRS with word 5 (key pair address) replaced by the
   lane's kp[l]. *)
op adrs_kp5 (a : W32.t Array8.t) (kp : W32.t Array4.t) (l : int) : W32.t Array8.t =
  a.[5 <- kp.[l]].

(* The input of a lane, for an address a: PK.seed || a || M_l. *)
op tlen_input (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (inp : W8.t Array_wots_sig4.t) (l : int) : W8.t list =
  Array_spx_n.to_list pk ++ adrs_bytes a ++ tlen_in inp l.

(* Byte i of the first block (the first 136 bytes) of the input: PK.seed,
   the address, then the start of M_l. *)
lemma tlen_first_byte (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (inp : W8.t Array_wots_sig4.t) (l i : int) :
  0 <= i =>
  nth W8.zero (take 136 (tlen_input pk a inp l)) i
  = if i < spx_n then pk.[i]
    else if i < spx_n + 32 then nth W8.zero (adrs_bytes a) (i - spx_n)
    else if i < 136 then inp.[l * (spx_len * spx_n) + (i - spx_n - 32)]
    else W8.zero.
proof.
move=> hi.                                                 (* a byte position *)
have hn := spx_n_bounds.                                   (* n is 16, 24 or 32 *)
have hl := spx_len_n.                                      (* len = 2n + 3 *)
case: (i < 136) => h136; last first.                       (* after the first block? *)
+ rewrite ifF 1:/# ifF 1:/# nth_out //.                    (* zero on both sides: past the first block ... *)
  by rewrite size_take //; smt(size_ge0).                  (* ... which has at most 136 bytes *)
rewrite nth_take // /tlen_input -!catA.                    (* byte i of PK.seed ++ (ADRS ++ M_l) *)
rewrite !nth_cat Array_spx_n.size_to_list size_adrs_bytes. (* in PK.seed, the address or M_l? *)
have -> : max 0 spx_n = spx_n by smt().                    (* PK.seed has n bytes *)
case: (i < spx_n) => h1.                                   (* in PK.seed? *)
+ by rewrite nth_to_list_n /#.                             (* byte i of PK.seed *)
case: (i - spx_n < 32) => h2.                              (* in the address? *)
+ smt().                                                   (* byte i - n of the address *)
rewrite /tlen_in nth_mkseq /=; first smt().                (* in M_l ... *)
smt().                                                     (* ... byte i - n - 32 *)
qed.

(* Here we prove that t_len_x4 always terminates. *)
lemma t_len_x4_ll : islossless M.t_len_x4.
proof.
proc.                                                                                                      (* replace the procedure by its body *)
while (true) (4 - l).                                                                                      (* the output: l counts up to 4 lanes *)
+ move=> z.                                                                                                (* the variant before the step *)
  wp.                                                                                                      (* the lane counter *)
  while (true) (inc - k).                                                                                  (* the n/8 words of lane l *)
  + move=> z'.                                                                                             (* the variant before the step *)
    by auto; smt().                                                                                        (* one more word *)
  by auto; smt().                                                                                          (* the inner loop stops; one more lane *)
wp.                                                                                                        (* l <- 0 *)
call _keccakf1600_avx2x4_ll.                                                                               (* the last permutation terminates *)
while (true) (4 - l).                                                                                      (* the padding: l counts up to 4 lanes *)
+ move=> z.                                                                                                (* the variant before the step *)
  by auto; smt().                                                                                          (* one more lane *)
wp.                                                                                                        (* l <- 0 and c *)
while (true) (inc - k).                                                                                    (* the last, partial block: k counts its words *)
+ move=> z.                                                                                                (* the variant before the step *)
  wp.                                                                                                      (* the word counter *)
  while (true) (4 - l).                                                                                    (* the four lanes of word k *)
  + move=> z'.                                                                                             (* the variant before the step *)
    by auto; smt().                                                                                        (* one more lane *)
  by auto; smt().                                                                                          (* one more word *)
wp.                                                                                                        (* inc and k *)
while (true) (W64.to_uint (W64.of_int ((spx_len * spx_n - (136 - spx_n - 32)) %/ 136)) - W64.to_uint blk). (* the middle blocks: blk counts up to their number *)
+ move=> z.                                                                                                (* the variant before the step *)
  wp.                                                                                                      (* the offset and the block counter *)
  call _keccakf1600_avx2x4_ll.                                                                             (* the permutation terminates *)
  while (true) (inc - k).                                                                                  (* the 17 words of the block *)
  + move=> z'.                                                                                             (* the variant before the step *)
    wp.                                                                                                    (* the word counter *)
    while (true) (4 - l).                                                                                  (* the four lanes of word k *)
    + move=> z''.                                                                                          (* the variant before the step *)
      by auto; smt().                                                                                      (* one more lane *)
    by auto; smt().                                                                                        (* one more word *)
  by auto; smt(ult_variant).                                                                               (* one more block *)
wp.                                                                                                        (* off and blk *)
call _keccakf1600_avx2x4_ll.                                                                               (* the first permutation terminates *)
while (true) (inc - k).                                                                                    (* the message bytes of the first block *)
+ move=> z.                                                                                                (* the variant before the step *)
  wp.                                                                                                      (* the word counter *)
  while (true) (4 - l).                                                                                    (* the four lanes of word k *)
  + move=> z'.                                                                                             (* the variant before the step *)
    by auto; smt().                                                                                        (* one more lane *)
  by auto; smt().                                                                                          (* one more word *)
wp.                                                                                                        (* inc and k *)
while (true) (4 - l).                                                                                      (* the key pair addresses: one per lane *)
+ move=> z.                                                                                                (* the variant before the step *)
  by auto; smt().                                                                                          (* one more lane *)
wp.                                                                                                        (* l <- 0 *)
while (true) (4 - k).                                                                                      (* ADRS: four 64-bit words *)
+ move=> z.                                                                                                (* the variant before the step *)
  wp.                                                                                                      (* the word counter *)
  while (true) (4 - l).                                                                                    (* the four lanes of word k *)
  + move=> z'.                                                                                             (* the variant before the step *)
    by auto; smt().                                                                                        (* one more lane *)
  by auto; smt().                                                                                          (* one more word *)
wp.                                                                                                        (* k <- 0 *)
while (true) (inc - k).                                                                                    (* PK.seed: n/8 words *)
+ move=> z.                                                                                                (* the variant before the step *)
  wp.                                                                                                      (* the word counter *)
  while (true) (4 - l).                                                                                    (* the four lanes of word k *)
  + move=> z'.                                                                                             (* the variant before the step *)
    by auto; smt().                                                                                        (* one more lane *)
  by auto; smt().                                                                                          (* one more word *)
wp.                                                                                                        (* inc and k *)
while (true) (25 - k).                                                                                     (* the zero state: 25 words *)
+ move=> z.                                                                                                (* the variant before the step *)
  by auto; smt().                                                                                          (* one more word *)
by auto; smt(W64.ultE).                                                                                    (* every loop stops *)
qed.


(* The input of a lane has n + 32 + len n bytes. *)
lemma size_tlen_input (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (inp : W8.t Array_wots_sig4.t) (l : int) :
  size (tlen_input pk a inp l) = spx_n + 32 + spx_len * spx_n.
proof.
rewrite /tlen_input /tlen_in !size_cat Array_spx_n.size_to_list size_adrs_bytes size_mkseq. (* n, 32 and len n bytes *)
smt(spx_n_bounds spx_len_n). (* max 0 n = n, max 0 (len n) = len n *)
qed.

(* The input is the first block, nb middle blocks (nb = (len n - (136 - n
   - 32)) / 136), and a last, partial block: nb + 1 whole blocks. *)
lemma tlen_nblocks :
  (spx_n + 32 + spx_len * spx_n) %/ 136 = (spx_len * spx_n - (136 - spx_n - 32)) %/ 136 + 1.
proof.
rewrite spx_len_n. (* len = 2n + 3 *)
by case: spx_n_cases => [->|[->|->]]. (* n = 16: 4 blocks, n = 24: 9, n = 32: 16 *)
qed.

(* Byte i of whole block j of the input is byte 136 j + i of the input. *)
lemma tlen_block_byte (X : W8.t list) (j i : int) :
  0 <= j => 136 * j + 136 <= size X => 0 <= i < 136 =>
  nth W8.zero (nth [] (BitEncoding.BitChunking.chunk 136 X) j) i = nth W8.zero X (136 * j + i).
proof.
move=> hj hs hi. (* a whole block and a byte in it *)
rewrite nth_chunk //. (* block j is bytes 136 j .. 136 j + 135 *)
rewrite nth_take 1,2:/#. (* byte i of the block ... *)
by rewrite nth_drop 1,2:/#. (* ... is byte 136 j + i of X *)
qed.

(* Byte p of the input of lane l, past PK.seed and the address, is byte
   p - n - 32 of M_l. *)
lemma tlen_msg_byte (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (inp : W8.t Array_wots_sig4.t) (l p : int) :
  spx_n + 32 <= p < spx_n + 32 + spx_len * spx_n =>
  nth W8.zero (tlen_input pk a inp l) p = inp.[l * (spx_len * spx_n) + (p - spx_n - 32)].
proof.
move=> hp. (* a byte of M_l *)
have hn := spx_n_bounds. (* n is 16, 24 or 32 *)
rewrite /tlen_input nth_cat size_cat Array_spx_n.size_to_list size_adrs_bytes. (* past PK.seed and the address ... *)
rewrite ifF; first smt(). (* ... *)
rewrite /tlen_in nth_mkseq /=; first smt(). (* ... byte p - n - 32 of M_l *)
congr; smt(). (* at the same position *)
qed.

(* Word k of the xor of two states is the xor of their words k. *)
lemma addstate_word (s1 s2 : W64.t Array25.t) (k : int) :
  0 <= k < 25 => (addstate s1 s2).[k] = s1.[k] `^` s2.[k].
proof.
move=> hk. (* a word *)
by rewrite /addstate /init_25_64 Array25.initiE. (* xored word by word *)
qed.

(* The state of a block (at most 136 bytes) is zero from word 17 on: the
   capacity and the rest of the rate are untouched. *)
lemma bytes2state_high (B : W8.t list) (k : int) :
  size B <= 136 => 17 <= k < 25 => (bytes2state B).[k] = W64.zero.
proof.
move=> hB hk. (* a block and a word past it *)
apply W8u8.wordP => b hb. (* byte by byte: byte b *)
rewrite bytes2state_byte 1..3:/#. (* byte 8k + b of the block ... *)
by rewrite nth_out 1:/# w64_0_byte. (* ... is past its end: zero *)
qed.

(* Absorbing one more whole block: xor its state in, then permute. *)
lemma iblocks_step (cs : W8.t list list) (b : int) :
  0 <= b < size cs =>
  stateabsorb_iblocks (take (b + 1) cs) st0
  = keccak_f1600_op (addstate (stateabsorb_iblocks (take b cs) st0) (bytes2state (nth [] cs b))).
proof.
move=> hb. (* a block of the list *)
by rewrite (take_nth []) // stateabsorb_iblocks_rcons /stateabsorb. (* one more block, absorbed and permuted *)
qed.

(* Absorbing the first block of X: the permutation of its state. *)
lemma iblocks_first (X : W8.t list) :
  136 <= size X =>
  stateabsorb_iblocks (take 1 (BitEncoding.BitChunking.chunk 136 X)) st0 = keccak_f1600_op (bytes2state (take 136 X)).
proof.
move=> hX. (* at least one block *)
rewrite (iblocks_step _ 0) /=. (* the first block, absorbed into the zero state *)
+ by rewrite BitEncoding.BitChunking.size_chunk //; smt(). (* there is a first block *)
rewrite take0 /stateabsorb_iblocks /= addstate_st0. (* the zero state plus the block *)
by rewrite nth_chunk // drop0. (* the block is the first 136 bytes *)
qed.

(* A 64-bit write at 64-bit position q of the four-way state, on lane
   words: word q / 4 of lane q mod 4 becomes v, the others are
   unchanged. *)
lemma st4x_set64_word (st : W256.t Array25.t) (q : int) (v : W64.t) (k i : int) :
  0 <= q < 100 => 0 <= k < 4 => 0 <= i < 25 =>
  (st4x_get (Array25.init (WArray800.get256 (WArray800.set64_direct (WArray800.init256 (fun j => st.[j])) (8 * q) v))) k).[i]
  = if q %% 4 = k /\ i = q %/ 4 then v else (st4x_get st k).[i].
proof.
move=> hq hk hi. (* a write, a lane and a word *)
apply W8u8.wordP => b hb. (* byte by byte: byte b *)
rewrite st4x_set64_byte //. (* the byte after the write *)
by case: (q %% 4 = k /\ i = q %/ 4). (* written, or not: the same on both sides *)
qed.

(* Small numbers fit in 64 bits: to_uint (of_int x) = x. *)
lemma to_uint_small (x : int) : 0 <= x < 100000 => W64.to_uint (W64.of_int x) = x.
proof.
move=> hx. (* a small number *)
by rewrite W64.of_uintK /= modz_small /#. (* x mod 2^64 = x *)
qed.

(* The code's offset into the input of lane l, for word k of middle block
   blk: l len n + (136 - n - 32) + 136 blk + 8k, without overflow. *)
lemma tlen_off (l bk k : int) :
  0 <= l < 4 => 0 <= bk < (spx_len * spx_n - (136 - spx_n - 32)) %/ 136 => 0 <= k < 17 =>
  W64.to_uint (W64.of_int (l * (spx_len * spx_n)) + W64.of_int (136 - spx_n - 32 + 136 * bk) + W64.of_int (8 * k))
  = l * (spx_len * spx_n) + (136 - spx_n - 32 + 136 * bk) + 8 * k.
proof.
move=> hl hb hk. (* a lane, a middle block and a word *)
have hn := spx_n_bounds. (* n is 16, 24 or 32 *)
have hl' := spx_len_n. (* len = 2n + 3 *)
have hs : forall x, 0 <= x < 100000 => W64.to_uint (W64.of_int x) = x. (* small numbers fit in 64 bits *)
+ by move=> x hx; rewrite W64.of_uintK /= modz_small /#. (* x mod 2^64 = x *)
by rewrite !W64.to_uintD_small !hs; smt(spx_n_cases). (* no sum wraps around *)
qed.

(* The code's 64-bit read of the input of lane l, at word k of middle
   block j (1 <= j <= nb): word k of the state of block j. *)
lemma tlen_word_mid (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (inp : W8.t Array_wots_sig4.t) (l j k : int) :
  0 <= l < 4 => 1 <= j <= (spx_len * spx_n - (136 - spx_n - 32)) %/ 136 => 0 <= k < 17 =>
  WArray_wots_sig4.get64_direct (WArray_wots_sig4.init8 (fun i => inp.[i]))
    (l * (spx_len * spx_n) + (136 - spx_n - 32 + 136 * (j - 1)) + 8 * k)
  = (bytes2state (nth [] (BitEncoding.BitChunking.chunk 136 (tlen_input pk a inp l)) j)).[k].
proof.
move=> hl hj hk. (* a lane, a middle block and a word *)
have hn := spx_n_bounds. (* n is 16, 24 or 32 *)
have hl' := spx_len_n. (* len = 2n + 3 *)
have hw : wots_sig4 = 4 * (spx_len * spx_n) by rewrite /wots_sig4 /wots_sig. (* four public keys of len n bytes *)
have hX := size_tlen_input pk a inp l. (* n + 32 + len n bytes *)
have hb : 136 * j + 136 <= size (tlen_input pk a inp l) by smt(spx_n_cases). (* block j is whole *)
apply W8u8.wordP => b hb'. (* byte by byte: byte b *)
rewrite bytes2state_byte 2,3:/#. (* byte 8k + b of block j ... *)
+ by rewrite BitEncoding.BitChunking.size_nth_chunk //; smt(). (* (a block has 136 bytes) *)
rewrite tlen_block_byte 1,2,3:/#. (* ... is byte 136 j + 8k + b of the input ... *)
rewrite tlen_msg_byte 1:/#. (* ... a byte of M_l *)
rewrite WArray_wots_sig4.get64E W8u8.pack8bE // W8u8.Pack.initiE //=. (* byte b of the read *)
rewrite /WArray_wots_sig4.init8 WArray_wots_sig4.initiE /=; first smt(). (* a byte of the input ... *)
by congr; smt(). (* ... at the same position *)
qed.

(* The four-way state during the build of the first block: in lane l,
   word k holds the first-block bytes for the address af l if D l k (the
   code has written it), and zeros otherwise. *)
op tlen_partial (st : W256.t Array25.t) (pk : W8.t Array_spx_n.t) (af : int -> W32.t Array8.t)
                (inp : W8.t Array_wots_sig4.t) (D : int -> int -> bool) : bool =
  forall l k b, 0 <= l < 4 => 0 <= k < 25 => 0 <= b < 8 =>
    (st4x_get st l).[k] \bits8 b
    = if D l k then nth W8.zero (take 136 (tlen_input pk (af l) inp l)) (8 * k + b) else W8.zero.

(* The partial state stays the same when the written words D and the
   addresses af change in a way that agrees on every byte. *)
lemma tlen_partial_ext (st : W256.t Array25.t) (pk : W8.t Array_spx_n.t) (af1 af2 : int -> W32.t Array8.t)
                       (inp : W8.t Array_wots_sig4.t) (D1 D2 : int -> int -> bool) :
  tlen_partial st pk af1 inp D1 =>
  (forall l k b, 0 <= l < 4 => 0 <= k < 25 => 0 <= b < 8 =>
     D1 l k = D2 l k
     /\ (D1 l k => nth W8.zero (take 136 (tlen_input pk (af1 l) inp l)) (8 * k + b)
                   = nth W8.zero (take 136 (tlen_input pk (af2 l) inp l)) (8 * k + b))) =>
  tlen_partial st pk af2 inp D2.
proof.
move=> h hD l k b hl hk hb.               (* byte b of word k of lane l *)
have -> := h l k b hl hk hb.              (* as in the old partial state *)
have [e1 e2] := hD l k b hl hk hb.        (* the same written words, the same bytes *)
by rewrite -e1; case: (D1 l k) => // /e2. (* written: the same byte; not written: zero *)
qed.

(* ADRS_l differs from ADRS only in word 5: bytes 20 .. 23. *)
lemma nth_adrs_kp5 (a : W32.t Array8.t) (kp : W32.t Array4.t) (l i : int) :
  0 <= i < 32 => !(20 <= i < 24) =>
  nth W8.zero (adrs_bytes (adrs_kp5 a kp l)) i = nth W8.zero (adrs_bytes a) i.
proof.
move=> hi h5.                           (* a byte outside word 5 *)
rewrite !nth_adrs_bytes //.             (* the bytes of words i / 4 *)
rewrite /adrs_kp5 Array8.get_setE 1:/#. (* word 5 replaced ... *)
by rewrite ifF 1:/#.                    (* ... but i / 4 is another word *)
qed.

(* The first-block bytes for ADRS_l and for ADRS agree outside bytes
   n + 20 .. n + 23 (ADRS word 5). *)
lemma tlen_first_kp5 (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (kp : W32.t Array4.t) (inp : W8.t Array_wots_sig4.t) (l i : int) :
  0 <= i => !(spx_n + 20 <= i < spx_n + 24) =>
  nth W8.zero (take 136 (tlen_input pk (adrs_kp5 a kp l) inp l)) i
  = nth W8.zero (take 136 (tlen_input pk a inp l)) i.
proof.
move=> hi h5.                                         (* a byte outside ADRS word 5 *)
rewrite !tlen_first_byte //.                          (* PK.seed, the address or M_l *)
case: (spx_n <= i < spx_n + 32) => ha; last by smt(). (* outside the address: the same *)
by rewrite nth_adrs_kp5 1,2:/#.                       (* in the address: the same byte *)
qed.

(* Here we prove that if t_len_x4 terminates, its output is correct: lane
   l of out is T_len of FIPS 205 on PK.seed, ADRS_l (ADRS with the key pair
   address kp[l]) and the lane's WOTS+ public key M_l. *)
lemma t_len_x4_correct (_in : W8.t Array_wots_sig4.t) (_pk : W8.t Array_spx_n.t) (_a : W32.t Array8.t) (_kp : W32.t Array4.t) :
  hoare [M.t_len_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ kp = _kp
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = T_l p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_kp5 _a _kp l)) (tlen_in _in l)].
proof.
proc.                                                                                                                                                                                                                   (* replace the procedure by its body *)
have hn := spx_n_bounds.                                                                                                                                                                                                (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                                                                                                                                                                                  (* n is a multiple of 8 *)
seq 4 : (#pre /\ tlen_partial st pkseed (fun _ => adrs) in_0 (fun _ _ => false)).                                                                                                                                       (* the zero state *)
+ while (#pre /\ zero = W256.zero /\ 0 <= k <= 25 /\ forall k', 0 <= k' < k => st.[k'] = W256.zero).                                                                                                                    (* invariant: words 0 .. k - 1 are zero *)
  + auto => &hr [[hp [hz [hk hb]]] hc].                                                                                                                                                                                 (* one more word *)
    split; first exact hp.                                                                                                                                                                                              (* the precondition is unchanged *)
    split; first exact hz.                                                                                                                                                                                              (* zero is unchanged *)
    split; first smt().                                                                                                                                                                                                 (* 0 <= k + 1 <= 25 *)
    move=> k' hk'.                                                                                                                                                                                                      (* word k' *)
    rewrite Array25.get_setE 1:/#.                                                                                                                                                                                      (* word k was just written *)
    smt().                                                                                                                                                                                                              (* zero, or an earlier zero word *)
  auto => &hr hp.                                                                                                                                                                                                       (* the loop entry and exit *)
  split; first smt().                                                                                                                                                                                                   (* on entry: no word yet *)
  move=> k0 st0 hc [hp' [hz [hk hb]]].                                                                                                                                                                                  (* on exit: all 25 words are zero *)
  split; first exact hp'.                                                                                                                                                                                               (* the precondition holds *)
  move=> l k b hl hk' hb'.                                                                                                                                                                                              (* byte b of word k of lane l *)
  by rewrite st4x_getiE // hb 1:/# zero_lane // w64_0_byte.                                                                                                                                                             (* is zero *)
seq 3 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ kp = _kp) /\ tlen_partial st pkseed (fun _ => adrs) in_0 (fun _ k' => k' < spx_n %/ 8)).                                                                           (* after PK.seed: words 0 .. n/8 - 1 of every lane *)
+ while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ kp = _kp) /\ inc = spx_n %/ 8 /\ 0 <= k <= inc /\ tlen_partial st pkseed (fun _ => adrs) in_0 (fun _ k' => k' < k)).                                               (* invariant: words 0 .. k - 1 *)
  + wp.                                                                                                                                                                                                                 (* the word counter *)
    while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ kp = _kp) /\ inc = spx_n %/ 8 /\ 0 <= k < inc /\ 0 <= l <= 4 /\ t = get64 (WArray_spx_n.init8 (fun i => pkseed.[i])) k
           /\ tlen_partial st pkseed (fun _ => adrs) in_0 (fun l' k' => k' < k \/ (k' = k /\ l' < l))).                                                                                                                 (* invariant: word k of lanes 0 .. l - 1 too *)
    + auto => &hr [[hp [hinc [hk [hl [ht hb]]]]] hc].                                                                                                                                                                   (* one more lane *)
      split; first exact hp.                                                                                                                                                                                            (* the precondition is unchanged *)
      split; first exact hinc.                                                                                                                                                                                          (* inc is unchanged *)
      split; first exact hk.                                                                                                                                                                                            (* k is unchanged *)
      split; first smt().                                                                                                                                                                                               (* 0 <= l + 1 <= 4 *)
      split; first exact ht.                                                                                                                                                                                            (* t is unchanged *)
      move=> l' k' b hl' hk' hb'.                                                                                                                                                                                       (* byte b of word k' of lane l' *)
      rewrite (st4x_set64_byte st{hr} (4 * k{hr} + l{hr}) t{hr} l' k' b) 1..4:/#.                                                                                                                                       (* the write: word k of lane l *)
      have e1 : (4 * k{hr} + l{hr}) %% 4 = l{hr} by smt().                                                                                                                                                              (* lane l ... *)
      have e2 : (4 * k{hr} + l{hr}) %/ 4 = k{hr} by smt().                                                                                                                                                              (* ... word k *)
      rewrite e1 e2 /=.                                                                                                                                                                                                 (* written, or not? *)
      case: (l{hr} = l' /\ k' = k{hr}) => h.                                                                                                                                                                            (* the written word? *)
      + rewrite ifT 1:/# tlen_first_byte 1:/# ifT 1:/#.                                                                                                                                                                 (* a byte of PK.seed in the first block *)
        rewrite ht WArray_spx_n.get64E W8u8.pack8bE // W8u8.Pack.initiE //=.                                                                                                                                            (* byte b of the read *)
        by rewrite /WArray_spx_n.init8 WArray_spx_n.initiE 1:/#; congr; smt().                                                                                                                                          (* is byte 8k + b of PK.seed *)
      have -> := hb l' k' b hl' hk' hb'.                                                                                                                                                                                (* another byte: as before the write *)
      smt().                                                                                                                                                                                                            (* still written, or still zero *)
    auto => &hr [[hp [hinc [hk hb]]] hc].                                                                                                                                                                               (* word k: entry and exit of the lane loop *)
    split.                                                                                                                                                                                                              (* entry, then exit *)
    + split; first exact hp.                                                                                                                                                                                            (* the precondition holds *)
      split; first exact hinc.                                                                                                                                                                                          (* inc *)
      split; first smt().                                                                                                                                                                                               (* k < inc *)
      split; first smt().                                                                                                                                                                                               (* l = 0 *)
      split; first done.                                                                                                                                                                                                (* t is the word read *)
      apply (tlen_partial_ext _ _ _ _ _ _ _ hb).                                                                                                                                                                        (* no lane of word k written yet *)
      smt().                                                                                                                                                                                                            (* the same words *)
    move=> l0 st0 hc' [hp' [hinc' [hk' [hl [ht hb']]]]].                                                                                                                                                                (* on exit: all four lanes *)
    split; first exact hp'.                                                                                                                                                                                             (* the precondition holds *)
    split; first exact hinc'.                                                                                                                                                                                           (* inc *)
    split; first smt().                                                                                                                                                                                                 (* 0 <= k + 1 <= inc *)
    apply (tlen_partial_ext _ _ _ _ _ _ _ hb').                                                                                                                                                                         (* word k of every lane written *)
    smt().                                                                                                                                                                                                              (* the same words *)
  auto => &hr [hp hb].                                                                                                                                                                                                  (* the PK.seed loop: entry and exit *)
  split.                                                                                                                                                                                                                (* entry, then exit *)
  + split; first exact hp.                                                                                                                                                                                              (* the precondition holds *)
    split; first done.                                                                                                                                                                                                  (* inc *)
    split; first smt().                                                                                                                                                                                                 (* k = 0 *)
    apply (tlen_partial_ext _ _ _ _ _ _ _ hb).                                                                                                                                                                          (* no word written yet *)
    smt().                                                                                                                                                                                                              (* the same words *)
  move=> k0 st0 hc [hp' [hinc [hk hb']]].                                                                                                                                                                               (* on exit: k0 = n/8 *)
  split; first exact hp'.                                                                                                                                                                                               (* the precondition holds *)
  apply (tlen_partial_ext _ _ _ _ _ _ _ hb').                                                                                                                                                                           (* words 0 .. n/8 - 1 written *)
  smt().                                                                                                                                                                                                                (* the same words *)
seq 2 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ kp = _kp) /\ tlen_partial st pkseed (fun _ => adrs) in_0 (fun _ k' => k' < spx_n %/ 8 + 4)).                                                                       (* after ADRS: words n/8 .. n/8 + 3 too *)
+ while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ kp = _kp) /\ 0 <= k <= 4 /\ tlen_partial st pkseed (fun _ => adrs) in_0 (fun _ k' => k' < spx_n %/ 8 + k)).                                                        (* invariant: ADRS words 0 .. 2k - 1 *)
  + wp.                                                                                                                                                                                                                 (* the word counter *)
    while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ kp = _kp) /\ 0 <= k < 4 /\ 0 <= l <= 4 /\ a = BSWAP_32 adrs.[2 * k] /\ b = BSWAP_32 adrs.[2 * k + 1]
           /\ tlen_partial st pkseed (fun _ => adrs) in_0 (fun l' k' => k' < spx_n %/ 8 + k \/ (k' = spx_n %/ 8 + k /\ l' < l))).                                                                                       (* invariant: ADRS words 2k, 2k + 1 in lanes 0 .. l - 1 too *)
    + auto => &hr [[hp [hk [hl [ha [hbw hb]]]]] hc].                                                                                                                                                                    (* one more lane: two 32-bit writes *)
      split; first exact hp.                                                                                                                                                                                            (* the precondition is unchanged *)
      split; first exact hk.                                                                                                                                                                                            (* k is unchanged *)
      split; first smt().                                                                                                                                                                                               (* 0 <= l + 1 <= 4 *)
      split; first exact ha.                                                                                                                                                                                            (* a is unchanged *)
      split; first exact hbw.                                                                                                                                                                                           (* b is unchanged *)
      move=> l' k' bb hl' hk' hbb.                                                                                                                                                                                      (* byte bb of word k' of lane l' *)
      rewrite (st4x_set32_byte _ (2 * (4 * (spx_n %/ 8 + k{hr}) + l{hr}) + 1)) 1..4:/#.                                                                                                                                 (* the second write: the high half *)
      rewrite (st4x_set32_byte st{hr} (2 * (4 * (spx_n %/ 8 + k{hr}) + l{hr}))) 1..4:/#.                                                                                                                                (* the first write: the low half *)
      have c1 : (2 * (4 * (spx_n %/ 8 + k{hr}) + l{hr})) %/ 2 %% 4 = l{hr} by smt().                                                                                                                                    (* both write lane l ... *)
      have c2 : (2 * (4 * (spx_n %/ 8 + k{hr}) + l{hr}) + 1) %/ 2 %% 4 = l{hr} by smt().                                                                                                                                (* ... *)
      have c3 : (2 * (4 * (spx_n %/ 8 + k{hr}) + l{hr})) %/ 8 = spx_n %/ 8 + k{hr} by smt().                                                                                                                            (* ... word n/8 + k ... *)
      have c4 : (2 * (4 * (spx_n %/ 8 + k{hr}) + l{hr}) + 1) %/ 8 = spx_n %/ 8 + k{hr} by smt().                                                                                                                        (* ... *)
      have c5 : (2 * (4 * (spx_n %/ 8 + k{hr}) + l{hr})) %% 2 = 0 by smt().                                                                                                                                             (* ... the low half ... *)
      have c6 : (2 * (4 * (spx_n %/ 8 + k{hr}) + l{hr}) + 1) %% 2 = 1 by smt().                                                                                                                                         (* ... and the high half *)
      rewrite c1 c2 c3 c4 c5 c6 /=.                                                                                                                                                                                     (* written, or not? *)
      case: (l{hr} = l' /\ k' = spx_n %/ 8 + k{hr}) => h.                                                                                                                                                               (* the written word? *)
      + case: (bb < 4) => hb4.                                                                                                                                                                                          (* the low half? *)
        + rewrite ifF 1:/# ifT 1:/# ifT 1:/#.                                                                                                                                                                           (* written by the first write; the byte is written *)
          rewrite tlen_first_byte 1:/# ifF 1:/# ifT 1:/# nth_adrs_bytes 1:/#.                                                                                                                                           (* the first-block byte: byte 3 - bb of ADRS word 2k *)
          rewrite ha bswap32_bits8 1:/#.                                                                                                                                                                                (* byte bb of the swapped word 2k *)
          by congr; [congr | ]; smt().                                                                                                                                                                                  (* the same byte *)
        rewrite ifT 1:/# ifT 1:/#.                                                                                                                                                                                      (* written by the second write; the byte is written *)
        rewrite tlen_first_byte 1:/# ifF 1:/# ifT 1:/# nth_adrs_bytes 1:/#.                                                                                                                                             (* the first-block byte: byte 7 - bb of ADRS word 2k + 1 *)
        rewrite hbw bswap32_bits8 1:/#.                                                                                                                                                                                 (* byte bb - 4 of the swapped word 2k + 1 *)
        by congr; [congr | ]; smt().                                                                                                                                                                                    (* the same byte *)
      rewrite ifF 1:/# ifF 1:/#.                                                                                                                                                                                        (* another byte: neither write ... *)
      have -> := hb l' k' bb hl' hk' hbb.                                                                                                                                                                               (* ... so as before *)
      smt().                                                                                                                                                                                                            (* still written, or still zero *)
    auto => &hr [[hp [hk hb]] hc].                                                                                                                                                                                      (* ADRS words 2k, 2k + 1: entry and exit of the lane loop *)
    split.                                                                                                                                                                                                              (* entry, then exit *)
    + do! (split; first smt()).                                                                                                                                                                                         (* the precondition, the counters, a and b *)
      apply (tlen_partial_ext _ _ _ _ _ _ _ hb).                                                                                                                                                                        (* no lane of the word written yet *)
      smt().                                                                                                                                                                                                            (* the same words *)
    move=> l0 st0 hc' [hp' [hk' [hl [ha [hbw hb']]]]].                                                                                                                                                                  (* on exit: all four lanes *)
    split; first exact hp'.                                                                                                                                                                                             (* the precondition holds *)
    split; first smt().                                                                                                                                                                                                 (* 0 <= k + 1 <= 4 *)
    apply (tlen_partial_ext _ _ _ _ _ _ _ hb').                                                                                                                                                                         (* the word written in every lane *)
    smt().                                                                                                                                                                                                              (* the same words *)
  auto => &hr [hp hb].                                                                                                                                                                                                  (* the ADRS loop: entry and exit *)
  split.                                                                                                                                                                                                                (* entry, then exit *)
  + split; first exact hp.                                                                                                                                                                                              (* the precondition holds *)
    split; first smt().                                                                                                                                                                                                 (* k = 0 *)
    apply (tlen_partial_ext _ _ _ _ _ _ _ hb).                                                                                                                                                                          (* the PK.seed words *)
    smt().                                                                                                                                                                                                              (* the same words *)
  move=> k0 st0 hc [hp' [hk hb']].                                                                                                                                                                                      (* on exit: k0 = 4 *)
  split; first exact hp'.                                                                                                                                                                                               (* the precondition holds *)
  apply (tlen_partial_ext _ _ _ _ _ _ _ hb').                                                                                                                                                                           (* words up to n/8 + 3 written *)
  smt().                                                                                                                                                                                                                (* the same words *)
seq 2 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ kp = _kp) /\ tlen_partial st pkseed (fun l' => adrs_kp5 adrs kp l') in_0 (fun _ k' => k' < spx_n %/ 8 + 4)).                                                       (* after the key pair addresses: ADRS_l in every lane *)
+ while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ kp = _kp) /\ 0 <= l <= 4 /\ tlen_partial st pkseed (fun l' => if l' < l then adrs_kp5 adrs kp l' else adrs) in_0 (fun _ k' => k' < spx_n %/ 8 + 4)).               (* invariant: lanes 0 .. l - 1 have their key pair address *)
  + auto => &hr [[hp [hl hb]] hc].                                                                                                                                                                                      (* one more lane *)
    split; first exact hp.                                                                                                                                                                                              (* the precondition is unchanged *)
    split; first smt().                                                                                                                                                                                                 (* 0 <= l + 1 <= 4 *)
    move=> l' k' bb hl' hk' hbb.                                                                                                                                                                                        (* byte bb of word k' of lane l' *)
    rewrite (st4x_set32_byte st{hr} (2 * (4 * (spx_n %/ 8 + 2) + l{hr}) + 1)) 1..4:/#.                                                                                                                                  (* the write: the high half of word n/8 + 2 of lane l *)
    have c1 : (2 * (4 * (spx_n %/ 8 + 2) + l{hr}) + 1) %/ 2 %% 4 = l{hr} by smt().                                                                                                                                      (* lane l ... *)
    have c3 : (2 * (4 * (spx_n %/ 8 + 2) + l{hr}) + 1) %/ 8 = spx_n %/ 8 + 2 by smt().                                                                                                                                  (* ... word n/8 + 2 ... *)
    have c5 : (2 * (4 * (spx_n %/ 8 + 2) + l{hr}) + 1) %% 2 = 1 by smt().                                                                                                                                               (* ... the high half *)
    rewrite c1 c3 c5 /=.                                                                                                                                                                                                (* written, or not? *)
    case: (l{hr} = l' /\ k' = spx_n %/ 8 + 2 /\ 4 <= bb < 8) => h /=.                                                                                                                                                   (* the written bytes? *)
    + rewrite ifT 1:/# ifT 1:/#.                                                                                                                                                                                        (* written, with the address ADRS_l *)
      rewrite tlen_first_byte 1:/# ifF 1:/# ifT 1:/# nth_adrs_bytes 1:/#.                                                                                                                                               (* a byte of ADRS_l word 5 ... *)
      rewrite /adrs_kp5 Array8.get_setE 1:/# ifT 1:/#.                                                                                                                                                                  (* ... which is kp[l] *)
      rewrite bswap32_bits8 1:/#.                                                                                                                                                                                       (* byte bb - 4 of the swapped kp[l] *)
      by congr; [congr | ]; smt().                                                                                                                                                                                      (* is byte 7 - bb of kp[l] *)
    have -> := hb l' k' bb hl' hk' hbb.                                                                                                                                                                                 (* another byte: as before the write *)
    case: (k' < spx_n %/ 8 + 4) => hk4 //.                                                                                                                                                                              (* a written word? *)
    case: (l' = l{hr}) => hll.                                                                                                                                                                                          (* lane l: now with ADRS_l *)
    + rewrite ifF 1:/# ifT 1:/#.                                                                                                                                                                                        (* the old and the new address of lane l *)
      rewrite tlen_first_kp5 1:/#; first smt().                                                                                                                                                                         (* agree outside ADRS word 5 *)
      done.                                                                                                                                                                                                             (* the same byte *)
    have -> : (l' < l{hr} + 1) = (l' < l{hr}) by smt().                                                                                                                                                                 (* another lane: the same address *)
    done.                                                                                                                                                                                                               (* the same byte *)
  auto => &hr [hp hb].                                                                                                                                                                                                  (* the key pair loop: entry and exit *)
  split.                                                                                                                                                                                                                (* entry, then exit *)
  + split; first exact hp.                                                                                                                                                                                              (* the precondition holds *)
    split; first smt().                                                                                                                                                                                                 (* l = 0 *)
    apply (tlen_partial_ext _ _ _ _ _ _ _ hb).                                                                                                                                                                          (* no key pair address written yet *)
    smt().                                                                                                                                                                                                              (* the same words and addresses *)
  move=> l0 st0 hc [hp' [hl hb']].                                                                                                                                                                                      (* on exit: all four lanes *)
  split; first exact hp'.                                                                                                                                                                                               (* the precondition holds *)
  apply (tlen_partial_ext _ _ _ _ _ _ _ hb').                                                                                                                                                                           (* ADRS_l in every lane *)
  smt().                                                                                                                                                                                                                (* l0 = 4 *)
seq 3 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ kp = _kp) /\ (forall l, 0 <= l < 4 => st4x_get st l = bytes2state (take 136 (tlen_input pkseed (adrs_kp5 adrs kp l) in_0 l)))).                                    (* the first block: in every lane, the state of its first 136 bytes *)
+ have hl := spx_len_n.                                                                                                                                                                                                 (* len = 2n + 3 *)
  have hw : wots_sig4 = 4 * (spx_len * spx_n) by rewrite /wots_sig4 /wots_sig.                                                                                                                                          (* four public keys of len n bytes *)
  while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ kp = _kp) /\ inc = (136 - spx_n - 32) %/ 8 /\ 0 <= k <= inc /\ tlen_partial st pkseed (fun l' => adrs_kp5 adrs kp l') in_0 (fun _ k' => k' < spx_n %/ 8 + 4 + k)). (* invariant: message words 0 .. k - 1 of the block *)
  + wp.                                                                                                                                                                                                                 (* the word counter *)
    while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ kp = _kp) /\ inc = (136 - spx_n - 32) %/ 8 /\ 0 <= k < inc /\ 0 <= l <= 4
           /\ tlen_partial st pkseed (fun l' => adrs_kp5 adrs kp l') in_0 (fun l' k' => k' < spx_n %/ 8 + 4 + k \/ (k' = spx_n %/ 8 + 4 + k /\ l' < l))).                                                               (* invariant: message word k in lanes 0 .. l - 1 too *)
    + auto => &hr [[hp [hinc [hk [hl' hb]]]] hc].                                                                                                                                                                       (* one more lane *)
      split; first exact hp.                                                                                                                                                                                            (* the precondition is unchanged *)
      split; first exact hinc.                                                                                                                                                                                          (* inc is unchanged *)
      split; first exact hk.                                                                                                                                                                                            (* k is unchanged *)
      split; first smt().                                                                                                                                                                                               (* 0 <= l + 1 <= 4 *)
      move=> l' k' bb hl'' hk' hbb.                                                                                                                                                                                     (* byte bb of word k' of lane l' *)
      rewrite (st4x_set64_byte st{hr} (4 * (spx_n %/ 8 + 4 + k{hr}) + l{hr})) 1..4:/#.                                                                                                                                  (* the write: message word k of lane l *)
      have e1 : (4 * (spx_n %/ 8 + 4 + k{hr}) + l{hr}) %% 4 = l{hr} by smt().                                                                                                                                           (* lane l ... *)
      have e2 : (4 * (spx_n %/ 8 + 4 + k{hr}) + l{hr}) %/ 4 = spx_n %/ 8 + 4 + k{hr} by smt().                                                                                                                          (* ... word n/8 + 4 + k *)
      rewrite e1 e2 /=.                                                                                                                                                                                                 (* written, or not? *)
      case: (l{hr} = l' /\ k' = spx_n %/ 8 + 4 + k{hr}) => h.                                                                                                                                                           (* the written word? *)
      + rewrite ifT 1:/# tlen_first_byte 1:/# ifF 1:/# ifF 1:/# ifT 1:/#.                                                                                                                                               (* a message byte in the first block *)
        rewrite WArray_wots_sig4.get64E W8u8.pack8bE // W8u8.Pack.initiE //=.                                                                                                                                           (* byte bb of the read *)
        rewrite /WArray_wots_sig4.init8 WArray_wots_sig4.initiE /=; first smt().                                                                                                                                        (* is a byte of the input ... *)
        by congr; smt().                                                                                                                                                                                                (* ... at the same position *)
      have -> := hb l' k' bb hl'' hk' hbb.                                                                                                                                                                              (* another byte: as before the write *)
      smt().                                                                                                                                                                                                            (* still written, or still zero *)
    auto => &hr [[hp [hinc [hk hb]]] hc].                                                                                                                                                                               (* message word k: entry and exit of the lane loop *)
    split.                                                                                                                                                                                                              (* entry, then exit *)
    + do! (split; first smt()).                                                                                                                                                                                         (* the precondition and the counters *)
      apply (tlen_partial_ext _ _ _ _ _ _ _ hb).                                                                                                                                                                        (* no lane of the word written yet *)
      smt().                                                                                                                                                                                                            (* the same words *)
    move=> l0 st0 hc' [hp' [hinc' [hk' [hl'' hb']]]].                                                                                                                                                                   (* on exit: all four lanes *)
    split; first exact hp'.                                                                                                                                                                                             (* the precondition holds *)
    split; first exact hinc'.                                                                                                                                                                                           (* inc *)
    split; first smt().                                                                                                                                                                                                 (* 0 <= k + 1 <= inc *)
    apply (tlen_partial_ext _ _ _ _ _ _ _ hb').                                                                                                                                                                         (* the word written in every lane *)
    smt().                                                                                                                                                                                                              (* the same words *)
  auto => &hr [hp hb].                                                                                                                                                                                                  (* the message loop: entry and exit *)
  split.                                                                                                                                                                                                                (* entry, then exit *)
  + split; first exact hp.                                                                                                                                                                                              (* the precondition holds *)
    split; first done.                                                                                                                                                                                                  (* inc *)
    split; first smt(spx_n_cases).                                                                                                                                                                                      (* k = 0 *)
    apply (tlen_partial_ext _ _ _ _ _ _ _ hb).                                                                                                                                                                          (* the PK.seed and ADRS words *)
    smt().                                                                                                                                                                                                              (* the same words *)
  move=> k0 st0 hc [hp' [hinc [hk hb']]].                                                                                                                                                                               (* on exit: the whole first block *)
  split; first exact hp'.                                                                                                                                                                                               (* the precondition holds *)
  move=> l hl''.                                                                                                                                                                                                        (* lane l *)
  apply Array25.ext_eq => k hk'.                                                                                                                                                                                        (* word by word: word k *)
  apply W8u8.wordP => bb hbb.                                                                                                                                                                                           (* byte by byte: byte bb *)
  have -> := hb' l k bb hl'' hk' hbb.                                                                                                                                                                                   (* the byte in the state *)
  pose X := tlen_input pkseed{hr} (adrs_kp5 adrs{hr} kp{hr} l) in_0{hr} l.                                                                                                                                              (* the input of lane l *)
  have e : (bytes2state (take 136 X)).[k] \bits8 bb = nth W8.zero (take 136 X) (8 * k + bb).                                                                                                                            (* the byte of the first block *)
  + apply bytes2state_byte => //.                                                                                                                                                                                       (* a byte of its state ... *)
    by rewrite size_take //; smt(size_ge0).                                                                                                                                                                             (* ... which has at most 136 bytes *)
  rewrite e.                                                                                                                                                                                                            (* the byte of the first block *)
  case: (k < spx_n %/ 8 + 4 + k0) => hk0 //.                                                                                                                                                                            (* written: the same byte *)
  rewrite tlen_first_byte 1:/#.                                                                                                                                                                                         (* not written: past the first block ... *)
  smt(spx_n_cases).                                                                                                                                                                                                     (* ... so zero *)
seq 1 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ kp = _kp) /\ forall l, 0 <= l < 4 => st4x_get st l = stateabsorb_iblocks (take 1 (BitEncoding.BitChunking.chunk 136 (tlen_input pkseed (adrs_kp5 adrs kp l) in_0 l))) st0). (* the first permutation: the first block absorbed *)
+ ecall (_keccakf1600_avx2x4_correct st). (* Keccak-f on every lane *)
  skip => &hr [hp hb] st' ->. (* the first block, its permutation *)
  split; first exact hp. (* the precondition is unchanged *)
  move=> l hl. (* lane l *)
  rewrite st4x_get_map // hb // iblocks_first //. (* Keccak-f of the state of the first block *)
  rewrite size_tlen_input. (* the input has at least 136 bytes *)
  smt(spx_n_bounds spx_len_n). (* n + 32 + len n >= 136 *)
seq 3 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ kp = _kp) /\ forall l, 0 <= l < 4 => st4x_get st l = stateabsorb_iblocks (BitEncoding.BitChunking.chunk 136 (tlen_input pkseed (adrs_kp5 adrs kp l) in_0 l)) st0). (* the middle blocks: all whole blocks absorbed *)
+ while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ kp = _kp) /\ W64.to_uint off = 136 - spx_n - 32 + 136 * W64.to_uint blk /\ 0 <= W64.to_uint blk <= ((spx_len * spx_n - (136 - spx_n - 32)) %/ 136) /\ forall l, 0 <= l < 4 => st4x_get st l = stateabsorb_iblocks (take (W64.to_uint blk + 1) (BitEncoding.BitChunking.chunk 136 (tlen_input pkseed (adrs_kp5 adrs kp l) in_0 l))) st0). (* invariant: blocks 0 .. blk absorbed; off is where block blk + 1 starts in M_l *)
  + wp. (* the offset and the block counter *)
    ecall (_keccakf1600_avx2x4_correct st). (* the permutation after the block *)
    while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ kp = _kp) /\ W64.to_uint off = 136 - spx_n - 32 + 136 * W64.to_uint blk /\ 0 <= W64.to_uint blk < ((spx_len * spx_n - (136 - spx_n - 32)) %/ 136) /\ inc = 136 %/ 8 /\ 0 <= k <= inc /\ forall l' k', 0 <= l' < 4 => 0 <= k' < 25 => (st4x_get st l').[k'] = if k' < k then (stateabsorb_iblocks (take (W64.to_uint blk + 1) (BitEncoding.BitChunking.chunk 136 (tlen_input pkseed (adrs_kp5 adrs kp l') in_0 l'))) st0).[k'] `^` (bytes2state (nth [] (BitEncoding.BitChunking.chunk 136 (tlen_input pkseed (adrs_kp5 adrs kp l') in_0 l')) (W64.to_uint blk + 1))).[k'] else (stateabsorb_iblocks (take (W64.to_uint blk + 1) (BitEncoding.BitChunking.chunk 136 (tlen_input pkseed (adrs_kp5 adrs kp l') in_0 l'))) st0).[k']). (* invariant: words 0 .. k - 1 of block blk + 1 xored in *)
    + wp. (* the word counter *)
      while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ kp = _kp) /\ W64.to_uint off = 136 - spx_n - 32 + 136 * W64.to_uint blk /\ 0 <= W64.to_uint blk < ((spx_len * spx_n - (136 - spx_n - 32)) %/ 136) /\ inc = 136 %/ 8 /\ 0 <= k < inc /\ 0 <= l <= 4 /\ forall l' k', 0 <= l' < 4 => 0 <= k' < 25 => (st4x_get st l').[k'] = if (k' < k \/ (k' = k /\ l' < l)) then (stateabsorb_iblocks (take (W64.to_uint blk + 1) (BitEncoding.BitChunking.chunk 136 (tlen_input pkseed (adrs_kp5 adrs kp l') in_0 l'))) st0).[k'] `^` (bytes2state (nth [] (BitEncoding.BitChunking.chunk 136 (tlen_input pkseed (adrs_kp5 adrs kp l') in_0 l')) (W64.to_uint blk + 1))).[k'] else (stateabsorb_iblocks (take (W64.to_uint blk + 1) (BitEncoding.BitChunking.chunk 136 (tlen_input pkseed (adrs_kp5 adrs kp l') in_0 l'))) st0).[k']). (* invariant: word k in lanes 0 .. l - 1 too *)
      + auto => &hr [[hp [hoff [hblk [hinc [hk [hl hS]]]]]] hc]. (* one more lane *)
        do 6! (split; first smt()). (* the precondition, the offset and the counters *)
        move=> l' k' hl' hk'. (* word k' of lane l' *)
        rewrite st4x_set64_word 1..3:/#. (* the write: word k of lane l *)
        have e1 : (4 * k{hr} + l{hr}) %% 4 = l{hr} by smt(). (* lane l ... *)
        have e2 : (4 * k{hr} + l{hr}) %/ 4 = k{hr} by smt(). (* ... word k *)
        rewrite e1 e2. (* written, or not? *)
        case: (l{hr} = l' /\ k' = k{hr}) => h /=. (* the written word? *)
        + have [hl0 hk0] := h. (* lane l, word k *)
          rewrite -hl0 hk0 ifT 1:/#. (* the word xored with the block word *)
          rewrite (x4_read_lane st{hr} k{hr} l{hr}) 1,2:/#. (* the read: lane l of word k ... *)
          rewrite -(st4x_getiE st{hr} l{hr} k{hr}) 1,2:/#. (* ... of the state *)
          rewrite (hS l{hr} k{hr}) 1,2:/# ifF 1:/#. (* not yet xored: the absorbed state *)
          have -> : off{hr} = W64.of_int (136 - spx_n - 32 + 136 * W64.to_uint blk{hr}) by rewrite -hoff W64.to_uintK. (* the offset of block blk + 1 *)
          rewrite tlen_off 1..3:/#. (* without overflow *)
          rewrite -(tlen_word_mid pkseed{hr} (adrs_kp5 adrs{hr} kp{hr} l{hr}) in_0{hr} l{hr} (W64.to_uint blk{hr} + 1) k{hr}) 1..3:/#. (* the block word is the read word *)
          smt(). (* at the same offset *)
        rewrite (hS l' k') 1,2:/#. (* another word: as before *)
        smt(). (* still xored, or not yet *)
      auto => &hr [[hp [hoff [hblk [hinc [hk hS]]]]] hc]. (* word k: entry and exit of the lane loop *)
      split. (* entry, then exit *)
      + do 6! (split; first smt()). (* the precondition, the offset and the counters *)
        move=> l' k' hl' hk'. (* word k' of lane l' *)
        rewrite (hS l' k') //. (* as before *)
        smt(). (* no lane of word k xored yet *)
      move=> l0 sx hc' [hp' [hoff' [hblk' [hinc' [hk' [hl' hS']]]]]]. (* on exit: all four lanes *)
      do 5! (split; first smt()). (* the precondition, the offset and the counters *)
      move=> l' k' hl'' hk''. (* word k' of lane l' *)
      rewrite (hS' l' k') //. (* as after the lane loop *)
      smt(). (* word k xored in every lane *)
    auto => &hr [[hp [hoff [hblk hS]]] hc]. (* block blk + 1: entry and exit of the word loop *)
    have hNB : W64.to_uint (W64.of_int ((spx_len * spx_n - (136 - spx_n - 32)) %/ 136)) = ((spx_len * spx_n - (136 - spx_n - 32)) %/ 136) by apply to_uint_small; smt(spx_n_cases spx_len_n). (* the number of middle blocks *)
    have hNB15 : (spx_len * spx_n - (136 - spx_n - 32)) %/ 136 <= 15. (* at most 15 middle blocks *)
    + by rewrite spx_len_n; case: spx_n_cases => [->|[->|->]]. (* 3, 8 or 15 *)
    move: hc; rewrite W64.ultE hNB => hc. (* blk < nb *)
    split. (* entry, then exit *)
    + do 5! (split; first smt()). (* the precondition, the offset and the counters *)
      move=> l' k' hl' hk'. (* word k' of lane l' *)
      by rewrite (hS l' hl') ifF 1:/#. (* nothing xored yet: the absorbed state *)
    move=> k0 sx hc' [hp' [hoff' [hblk' [hinc' [hk' hS']]]]] st' ->. (* on exit: all 17 words xored; then the permutation *)
    have hb1 : W64.to_uint (blk{hr} + W64.of_int 1) = W64.to_uint blk{hr} + 1. (* blk + 1 does not wrap around *)
    + by rewrite W64.to_uintD_small !to_uint_small //=; smt(). (* blk < nb *)
    have ho1 : W64.to_uint (off{hr} + W64.of_int 136) = W64.to_uint off{hr} + 136. (* nor does off + 136 *)
    + by rewrite W64.to_uintD_small !to_uint_small //=; smt(). (* off is small *)
    split; first exact hp'. (* the precondition holds *)
    split; first smt(). (* the offset of block blk + 2 *)
    split; first smt(). (* 0 <= blk + 1 <= nb *)
    move=> l hl. (* lane l *)
    rewrite st4x_get_map // hb1. (* Keccak-f of the xored lane *)
    rewrite (iblocks_step _ (W64.to_uint blk{hr} + 1)). (* absorbing block blk + 1: xor, then permute *)
    + smt(BitEncoding.BitChunking.size_chunk size_tlen_input tlen_nblocks). (* block blk + 1 is whole *)
    apply (congr1 keccak_f1600_op). (* the same xored state *)
    apply Array25.ext_eq => k' hkw. (* word by word: word k' *)
    rewrite addstate_word // (hS' l k') 1,2:/#. (* the xor of the words *)
    case: (k' < k0) => hk0 //. (* xored by the loop: the same *)
    rewrite bytes2state_high 2:/#. (* past the block: its state word is zero *)
    + smt(BitEncoding.BitChunking.size_nth_chunk size_tlen_input tlen_nblocks). (* (a block has 136 bytes) *)
    by rewrite W64.xorw0. (* xoring zero changes nothing *)
  admit.
admit. (* the rest: not proved yet *)
qed.
end HashX4ShakeT.
