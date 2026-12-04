(* HashProps.ec: supporting lemmas of HashT.ec, for the SHAKE H_msg and
   PRF_msg. Those two absorb their input byte by byte into a 25-word Keccak
   state, and permute a full block only when the next byte arrives (lazy
   permutation); the lemmas below relate that to the sponge of fips202. They
   hold for every family, so they are stated once, outside the family
   theories. *)

require import AllCore List IntDiv.
from Jasmin require import JModel_x86.
require import JWordList.
from CryptoSpecs require import FIPS202_Keccakf1600 FIPS202_SHA3_Spec Keccakf1600_Spec Keccak1600_Spec.
from JazzEC require import WArray200 Array25.
require import Keccak1600_statebytes Keccak1600_updstate.
require FIPS202_Bytes.
require import FIPS205_Encoding.

lemma set8_addstate_at (st : W64.t Array25.t) (o : int) (b : W8.t) :
  0 <= o < 200 =>
  stwords (WArray200.set8 (stbytes st) o (WArray200.get8 (stbytes st) o `^` b))
  = addstate_at st o [b].
proof.
move=> ho.                                                            (* the offset is inside the state *)
apply stbytes_inj.                                                    (* compare the states bytewise *)
rewrite stwordsK /addstate_at stwordsK tP => i hi.                    (* one byte index i at a time *)
rewrite /set8 /get8 WArray200.get_setE 1:// WArray200.filliE 1:// /=. (* unfold both sides at i *)
smt().                                                                (* byte o changes, the rest stays *)
qed.

(* Lazy absorption. After absorbing the nonempty list l, the state st holds
   off = ((size l - 1) mod 136) + 1 bytes of the current block, so a full block
   (off = 136) is not yet permuted: the permutation waits for the next byte. *)
op labsorb (l : W8.t list) (st : W64.t Array25.t) (off : int) : bool =
  0 < size l /\ off = (size l - 1) %% 136 + 1 /\
  pabsorb_spec 136 l (if off = 136 then keccak_f1600_op st else st).

(* One byte step of the H_msg / PRF_msg loops: permute a full block first,
   then XOR the byte in at the offset. *)
lemma labsorb_step l st off b :
  labsorb l st off =>
  labsorb (l ++ [b])
    (addstate_at (if 136 <= off then keccak_f1600_op st else st) (if 136 <= off then 0 else off) [b])
    ((if 136 <= off then 0 else off) + 1).
proof.
rewrite /labsorb.                                                           (* unfold the invariant *)
move=> [hsz [hoff hst]].                                                    (* size, offset, sponge state *)
have hm : 0 <= (size l - 1) %% 136 < 136 by smt(modz_ge0 ltz_pmod).         (* bounds of the residue *)
case: (136 <= off) => hfull.                                                (* is the block full? *)
- have hst' : pabsorb_spec 136 l (keccak_f1600_op st).                      (* full: permuted state absorbs l *)
  + by move: hst; rewrite (_ : off = 136) 1:/#.                             (* off is exactly 136 *)
  have hl0 : size l %% 136 = 0 by smt().                                    (* l ends on a block boundary *)
  rewrite size_cat /=.                                                      (* size (l ++ [b]) = size l + 1 *)
  do split; 1,2: smt().                                                     (* size and offset arithmetic *)
  have := pabsorb_last_at 136 l [b] 0 (keccak_f1600_op st) 0 _ _ _ _ => //. (* b starts a block *)
  + by rewrite hl0.                                                         (* the offset in the new block is 0 *)
  by rewrite take0 cats0.                                                   (* nothing of [b] absorbed yet *)
have hst' : pabsorb_spec 136 l st.                                          (* not full: st absorbs l *)
- by move: hst; rewrite (_ : off <> 136) 1:/#.                              (* off is below 136 *)
have hl : off = size l %% 136 by smt().                                     (* off is the block offset of l *)
rewrite size_cat /=.                                                        (* size (l ++ [b]) = size l + 1 *)
do split; 1,2: smt().                                                       (* size and offset arithmetic *)
case: (off + 1 = 136) => hend /=.                                           (* does b fill the block? *)
- have := pabsorb_fill_at 136 l [b] 0 st off _ _ _ _ => //.                 (* b fills it: eager permutation *)
  + smt().                                                                  (* b is the last byte of the block *)
  + by rewrite take0 cats0.                                                 (* nothing of [b] absorbed yet *)
  rewrite (_ : 136 - off = 1) 1:/# /=.                                      (* the rest of the block is [b] *)
  by rewrite /pabsorb_spec.                                                 (* the eager spec is the goal *)
have := pabsorb_last_at 136 l [b] 0 st off _ _ _ _.                         (* b stays inside the block *)
- by [].                                                                    (* 0 <= 0 <= 1 *)
- by rewrite hl.                                                            (* the offset of b is off *)
- smt().                                                                    (* b does not fill the block *)
- by rewrite take0 cats0.                                                   (* nothing of [b] absorbed yet *)
by rewrite drop0.                                                           (* all of [b] is absorbed *)
qed.

(* The prefix the loops start from: a state whose bytes are those of the
   short list p (then zeros) has lazily absorbed p. *)
lemma labsorb_prefix (p : W8.t list) (st : W64.t Array25.t) :
  0 < size p < 136 =>
  (forall i, 0 <= i < 200 => (stbytes st).[i] = nth W8.zero p i) =>
  labsorb p st (size p).
proof.
move=> hp hb.                                                 (* p is short; the bytes of st *)
rewrite /labsorb.                                             (* unfold the invariant *)
split; 1: smt().                                              (* p is nonempty *)
split; 1: smt().                                              (* the offset is size p *)
rewrite (_ : size p <> 136) 1:/# /=.                          (* the block is not full *)
rewrite /pabsorb_spec /= chunk0 1:/# chunkremains_small 1:/#. (* no full block, p remains *)
rewrite /stateabsorb_iblocks /= addstate_st0 -bytes2stbytesP. (* the state of the bytes of p *)
apply stbytes_inj.                                            (* compare the states bytewise *)
rewrite stwordsK tP => i hi.                                  (* one byte index i at a time *)
by rewrite hb 1:// get_of_list.                               (* both are byte i of p *)
qed.

(* The end of absorbing: permute a full block, XOR the trail byte 0x1F at
   the offset, then the rate bit 0x80 at byte 135; that is the absorb of
   the sponge of fips202 (before its last permutation). *)
lemma labsorb_finish l st off :
  labsorb l st off =>
  addratebit 136
    (addstate_at (if 136 <= off then keccak_f1600_op st else st)
                 (if 136 <= off then 0 else off) [W8.of_int 31])
  = ABSORB1600 (W8.of_int 31) 136 l.
proof.
rewrite /labsorb.                                                                                     (* unfold the invariant *)
move=> [hsz [hoff hst]].                                                                              (* size, offset, sponge state *)
have hm : 0 <= (size l - 1) %% 136 < 136 by smt(modz_ge0 ltz_pmod).                                   (* bounds of the residue *)
have [hst' ho] : pabsorb_spec 136 l (if 136 <= off then keccak_f1600_op st else st)
              /\ (if 136 <= off then 0 else off) = size l %% 136.                                     (* after the permute, eager form *)
- case: (136 <= off) => hfull.                                                                        (* is the block full? *)
  + by move: hst; rewrite (_ : off = 136) 1:/# /=; smt().                                             (* full: permuted, offset 0 *)
  by move: hst; rewrite (_ : off <> 136) 1:/# /=; smt().                                              (* not full: as it is *)
have [h _] := pabsorb_last 136 l [] 0 (if 136 <= off then keccak_f1600_op st else st) 31 _ _ _ => //. (* fips202: the last block *)
- smt(modz_ge0 ltz_pmod).                                                                             (* the trail byte fits the block *)
- by rewrite take0 cats0.                                                                             (* l is absorbed *)
rewrite cats0 /= in h.                                                                                (* l ++ [] = l *)
rewrite -h addstate_atE 1:/# ho.                                                                      (* XOR at the offset, zero padded *)
by rewrite cats0.                                                                                     (* the same padded list *)
qed.

(* Squeezing at most one block (m <= 136 bytes): byte i of the output is
   byte i of the permuted state. *)
lemma squeeze_one_block (m i : int) (st : W64.t Array25.t) :
  m <= 136 => 0 <= i < m =>
  nth W8.zero (SQUEEZE1600 136 m st) i = (stbytes (keccak_f1600_op st)).[i].
proof.
move=> hm hi.                                           (* one block; i is a valid index *)
rewrite nth_SQUEEZE1600 1,2:/#.                         (* fips202: byte i of the output *)
by rewrite divz_small 1:/# modz_small 1:/# /st_i iter1. (* block 0, after one permutation *)
qed.

(* SHAKE256 with an l-byte output is the sponge of fips202 with rate 136
   and trail byte 0x1F. *)
lemma shake256_sponge (x : W8.t list) (l : int) :
  FIPS202_Bytes.shake256 x (8 * l)
  = SQUEEZE1600 136 l (ABSORB1600 (W8.of_int 31) 136 x).
proof.
rewrite FIPS202_Bytes.shake256E.                          (* the byte form of SHAKE256 *)
by rewrite /SHAKE256 /KECCAK1600 /c512_r8 /SHAKE_DS_BYTE. (* the sponge, rate 136, trail 0x1F *)
qed.

(* toByte(x, 1) is the single byte x mod 256. *)
lemma toByte1 (x : int) : toByte x 1 = [W8.of_int x].
proof.
rewrite /toByte range_ltn 1:// range_geq 1:// /=. (* one step of the fold *)
by rewrite /zeros /put /= nseq1 /= W8.of_int_mod. (* the byte x mod 256 *)
qed.

(* The rate bit, in the form the code XORs it in: byte 135 ^ 0x80. *)
lemma addratebit_set8 (st : W64.t Array25.t) :
  stwords (WArray200.set8 (stbytes st) 135 (WArray200.get8 (stbytes st) 135 `^` W8.of_int 128))
  = addratebit 136 st.
proof.
by rewrite /addratebit /addratebit8 /set8 /get8. (* the same byte update *)
qed.

(* Writing the prefix. H_msg and PRF_msg write their short prefix p
   (R || PK.seed || PK.root || 0 || |ctx|, resp. SK.prf || opt_rand || 0 ||
   |ctx|) into the zero state with plain stores of 1, 16 or 32 bytes, by n.
   qprefix p j st: the first j bytes of st are those of p, the rest zero. *)
op qprefix (p : W8.t list) (j : int) (st : W64.t Array25.t) =
  forall k, 0 <= k < 200 =>
    (stbytes st).[k] = if k < j then nth W8.zero p k else W8.zero.

(* The zero state holds no byte of p yet ... *)
lemma qprefix0 p : qprefix p 0 st0.
proof.
move=> k hk /=.                                               (* byte k of the zero state *)
rewrite WArray200.initiE 1:// /= /st0 Array25.initiE 1:/# /=. (* a byte of the zero word *)
by rewrite (_ : !(k < 0)) 1:/# /= W8u8.get_zero.              (* is zero *)
qed.

(* ... storing byte j of p adds it ... *)
lemma qprefix_set8 p j j' st b :
  j' = j + 1 => 0 <= j < 200 => b = nth W8.zero p j =>
  qprefix p j st => qprefix p j' (stwords ((stbytes st).[j <- b])).
proof.
move=> -> hj -> hq k hk.                  (* byte k of the new state *)
rewrite stwordsK WArray200.get_setE 1://. (* is b at j, the old byte elsewhere *)
smt().                                    (* either way, as qprefix (j + 1) *)
qed.

(* ... storing the 16 bytes j .. j + 15 of p adds them ... *)
lemma qprefix_set128 p j j' st (w : W128.t) :
  j' = j + 16 => 0 <= j => j + 16 <= 200 =>
  (forall t, 0 <= t < 16 => w \bits8 t = nth W8.zero p (j + t)) =>
  qprefix p j st => qprefix p j' (stwords (WArray200.set128_direct (stbytes st) j w)).
proof.
move=> -> hj0 hj1 hw hq k hk.                                (* byte k of the new state *)
rewrite stwordsK WArray200.set128E WArray200.initiE 1:// /=. (* the store, bytewise *)
case: (j <= k < j + 16) => hc.                               (* inside the stored word or not *)
- by rewrite hw 1:/# /#.                                     (* inside: byte k of p *)
smt().                                                       (* outside: as before *)
qed.

(* ... and so does storing the 32 bytes j .. j + 31. *)
lemma qprefix_set256 p j j' st (w : W256.t) :
  j' = j + 32 => 0 <= j => j + 32 <= 200 =>
  (forall t, 0 <= t < 32 => w \bits8 t = nth W8.zero p (j + t)) =>
  qprefix p j st => qprefix p j' (stwords (WArray200.set256_direct (stbytes st) j w)).
proof.
move=> -> hj0 hj1 hw hq k hk.                                (* byte k of the new state *)
rewrite stwordsK WArray200.set256E WArray200.initiE 1:// /=. (* the store, bytewise *)
case: (j <= k < j + 32) => hc.                               (* inside the stored word or not *)
- by rewrite hw 1:/# /#.                                     (* inside: byte k of p *)
smt().                                                       (* outside: as before *)
qed.

(* Once all of p is written, the state has lazily absorbed p. *)
lemma qprefix_labsorb p st :
  0 < size p < 136 => qprefix p (size p) st => labsorb p st (size p).
proof.
move=> hp hq.                    (* p is short; st holds p *)
apply labsorb_prefix => // k hk. (* byte k of st is byte k of p ... *)
rewrite hq 1://.                 (* ... by qprefix ... *)
smt(nth_out).                    (* ... also past the end of p *)
qed.

(* The bytes of a short absorb, as the thash_x4 code builds its state by
   hand: the message x, the trail byte 0x1F right after it, the rate bit 0x80
   at byte 135, and zeros elsewhere. *)
lemma absorb_short_bytes (x : W8.t list) (k : int) :
  0 < size x < 135 => 0 <= k < 200 =>
  (stbytes (ABSORB1600 (W8.of_int 31) 136 x)).[k]
  = if k < size x then nth W8.zero x k
    else if k = size x then W8.of_int 31
    else if k = 135 then W8.of_int 128 else W8.zero.
proof.
move=> hx hk.                                                                                   (* x is short; k is a state byte *)
pose st := stwords (WArray200.init (fun i => if i < size x then nth W8.zero x i else W8.zero)). (* the state holding x *)
have hq : qprefix x (size x) st.                                                                (* st holds the bytes of x *)
- move=> j hj.                                                                                  (* byte j of st *)
  by rewrite /st stwordsK WArray200.initiE.                                                     (* is byte j of x, or zero *)
have hl := qprefix_labsorb x st _ hq.                                                           (* st has lazily absorbed x *)
- smt().                                                                                        (* x is short *)
rewrite -(labsorb_finish _ _ _ hl) (_ : !(136 <= size x)) 1:/# /=.                              (* absorb = trail byte, rate bit *)
rewrite -addratebit_set8 stwordsK /set8 /get8 WArray200.get_setE 1:// /=.                       (* the rate bit, bytewise *)
rewrite /addstate_at !stwordsK !WArray200.filliE 1,2:// /=.                                     (* the trail byte, bytewise *)
rewrite WArray200.initiE 1:// /=.                                                               (* the bytes of st *)
case: (k = 135) => [->|h135] /=.                                                                (* the rate byte or not *)
- rewrite (_ : !(size x <= 135 < size x + 1)) 1:/# (_ : !(135 < size x)) 1:/#
          (_ : 135 <> size x) 1:/# /=.                                                          (* 0 ^ 0x80 *)
  by [].                                                                                        (* is 0x80 *)
case: (k < size x) => hlt.                                                                      (* inside x or not *)
- by rewrite (_ : !(size x <= k < size x + 1)) 1:/#.                                            (* inside: byte k of x *)
case: (k = size x) => [-> /=|hne].                                                              (* the trail byte or not *)
- by rewrite (_ : size x < size x + 1) 1:/#.                                                    (* trail: 0x1F *)
by rewrite (_ : !(size x <= k < size x + 1)) 1:/#.                                              (* elsewhere: zero *)
qed.

(* ------------------------------------------------------------------ *)
(* The AVX2 steps of thash_x4 (SHAKE), which builds four Keccak states
   side by side, 64-bit lane l of each 256-bit word holding state l.
   Each fact is checked bit by bit by the circuit tactic. *)

(* VPSHUFB with the THASH_X4_BSWAP32 mask reverses the bytes of each
   32-bit word: ADRS words are stored big-endian. *)
lemma vpshufb_bswap32_bits8 (w : W256.t) (i : int) :
  0 <= i < 32 =>
  VPSHUFB_256 w (W256.of_int 5450820224535587589046646557282624883716316803370763927244989279700374323715) \bits8 i
  = w \bits8 (4 * (i %/ 4) + 3 - i %% 4).
proof.
move=> hi.                                (* i is a byte of the word *)
have : i \in iota_ 0 32 by smt(mem_iota). (* one of the 32 bytes *)
move: i hi => i _.                        (* forget the bounds *)
move: i.                                  (* for all i in the list *)
apply/List.allP.                          (* check every listed i *)
rewrite -iotaredE /=.                     (* the 32 values of i *)
by circuit.                               (* bit by bit *)
qed.

(* VPERMQ with the immediates (j, j, j, j) broadcasts the 64-bit lane j. *)
lemma VPERMQ_bcast0 (a : W256.t) : VPERMQ a (W8.of_int 0) = VPBROADCAST_4u64 (a \bits64 0).
proof.
by circuit. (* bit by bit *)
qed.

lemma VPERMQ_bcast1 (a : W256.t) : VPERMQ a (W8.of_int 85) = VPBROADCAST_4u64 (a \bits64 1).
proof.
by circuit. (* bit by bit *)
qed.

lemma VPERMQ_bcast2 (a : W256.t) : VPERMQ a (W8.of_int 170) = VPBROADCAST_4u64 (a \bits64 2).
proof.
by circuit. (* bit by bit *)
qed.

(* VMOV_64, VPINSR_2u64, zeroextu256 and VINSERTI128 put the four
   64-bit words a, b, c, d in the four lanes. *)
lemma u256_insert4 (a b c d : W64.t) :
  let v = VINSERTI128 (zeroextu256 (VPINSR_2u64 (VMOV_64 a) b (W8.of_int 1)))
              (VPINSR_2u64 (VMOV_64 c) d (W8.of_int 1)) (W8.of_int 1) in
  v \bits64 0 = a /\ v \bits64 1 = b /\ v \bits64 2 = c /\ v \bits64 3 = d.
proof.
by circuit. (* bit by bit *)
qed.

(* THASH_X4_PAD_1F: the trail byte 0x1F in byte 0 of each lane ... *)
lemma pad1F_bits8 (i : int) : 0 <= i < 32 =>
  W256.of_int 194590153796987103689458225493986751267109480675054880555039 \bits8 i
  = if i %% 8 = 0 then W8.of_int 31 else W8.zero.
proof.
move=> hi.                                (* i is a byte of the word *)
have : i \in iota_ 0 32 by smt(mem_iota). (* one of the 32 bytes *)
move: i hi => i _.                        (* forget the bounds *)
move: i.                                  (* for all i in the list *)
apply/List.allP.                          (* check every listed i *)
rewrite -iotaredE /=.                     (* the 32 values of i *)
by circuit.                               (* bit by bit *)
qed.

(* ... and THASH_X4_PAD_80: the rate bit 0x80 in byte 7 of each lane. *)
lemma pad80_bits8 (i : int) : 0 <= i < 32 =>
  W256.of_int (-57896044618658097708646941636650613544546956437755979579936703605971808681984) \bits8 i
  = if i %% 8 = 7 then W8.of_int 128 else W8.zero.
proof.
move=> hi.                                (* i is a byte of the word *)
have : i \in iota_ 0 32 by smt(mem_iota). (* one of the 32 bytes *)
move: i hi => i _.                        (* forget the bounds *)
move: i.                                  (* for all i in the list *)
apply/List.allP.                          (* check every listed i *)
rewrite -iotaredE /=.                     (* the 32 values of i *)
by circuit.                               (* bit by bit *)
qed.

(* Byte b of 64-bit lane l of a 256-bit word is its byte 8 l + b. *)
lemma bits64_bits8_256 (w : W256.t) (l b : int) :
  0 <= l < 4 => 0 <= b < 8 => (w \bits64 l) \bits8 b = w \bits8 (8 * l + b).
proof.
move=> hl hb.                                                         (* a lane and a byte of it *)
apply W8.wordP => t ht.                                               (* bit t of that byte *)
by rewrite W8u8.bits8iE // W4u64.bits64iE 1:/# W32u8.bits8iE 1:/# /#. (* is bit 64 l + 8 b + t of w *)
qed.

(* Word i of a short absorb, given its eight bytes (absorb_short_bytes). *)
lemma absorb_word (x : W8.t list) (i : int) (v : W64.t) :
  0 < size x < 135 => 0 <= i < 25 =>
  (forall b, 0 <= b < 8 => v \bits8 b =
     if 8 * i + b < size x then nth W8.zero x (8 * i + b)
     else if 8 * i + b = size x then W8.of_int 31
     else if 8 * i + b = 135 then W8.of_int 128 else W8.zero) =>
  (ABSORB1600 (W8.of_int 31) 136 x).[i] = v.
proof.
move=> hx hi hv.                                                               (* x is short; the bytes of v *)
apply W8u8.wordP => b hb.                                                      (* compare byte b *)
rewrite hv 1://.                                                               (* byte b of v *)
have := stbytes_get (ABSORB1600 (W8.of_int 31) 136 x) (8 * i + b) _.           (* state byte 8 i + b ... *)
- smt().                                                                       (* ... is a state byte ... *)
rewrite (_ : (8 * i + b) %/ 8 = i) 1:/# (_ : (8 * i + b) %% 8 = b) 1:/# => <-. (* ... byte b of word i *)
by rewrite absorb_short_bytes 1,2:/#.                                          (* the bytes of the absorb *)
qed.

(* The 64-bit lanes of the zero vector are zero. *)
lemma zero256_bits64 (l : int) : W256.of_int 0 \bits64 l = W64.zero.
proof.
apply W64.wordP => t ht.                                              (* bit t *)
by rewrite W4u64.bits64iE // W256.of_intwE W64.zerowE /= /int_bit /=. (* of 0 is false *)
qed.
