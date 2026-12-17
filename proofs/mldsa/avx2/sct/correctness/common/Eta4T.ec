require import AllCore List IntDiv RealExp.
from Jasmin require import JModel_x86.
require import CircuitBindings Bindings JWordExtra.
from Spec require import GFq Rq Parameters MLDSA_W32_Rep.
from JazzEC require import Array256 Array128 WArray128.
require import XArray256 XArray128 XWord4.
require import ArrayExtra JWord_extra EclibExtra JWordList.
from JazzEC require import WArray1024 WArray128.
require BaseT ErrorPolynomialT.

(* the 32-bit reads of the encoding *)
clone BSWAS as BSWAS_128u8_32 with
      op asize <- 128, op bsize <- 8, op ssize <- 32,
  theory A    <- Array128, theory BSA <- BSA128,
  theory WB   <- W8  { rename "_XX" as "_8" }, theory WEB <- WE8, theory BSWB <- BSW8,
  theory WS   <- W32 { rename "_XX" as "_32" }, theory WES <- WE32, theory BSWS <- BSW32,
  theory BSWA <- BSWA_128u8
  proof le_size by done.

lemma BSWAS_128u8_32_slicegetE o (p : W8.t Array128.t) :
  0 <= o * 8 <= 128 * 8 - 32 =>
  get32_direct (WArray128.init8 (fun i => p.[i])) o = BSWAS_128u8_32.sliceget p (o * 8).
proof.
move=> ho; rewrite /get32_direct /pack4_t; apply W32.wordP => k kb.
rewrite /BSWAS_128u8_32.sliceget W32.get_bits2w // /BSWAS_128u8_32.tobits.
rewrite initiE 1:/# /= initiE 1:/# /= initiE 1:/# /=.
rewrite nth_take 1,2:/# nth_drop 1,2:/# (BitEncoding.BitChunking.nth_flatten false 8).
+ by rewrite allP => x /mapP [? [_ ->]].
rewrite (nth_map witness); 1: by rewrite size_to_list; smt().
by rewrite get_to_list get_w2bits /#.
qed.

(* The encoding of a polynomial with coefficients in [-Eta, Eta], for the
   sets where Eta = 4 (ML-DSA-65): 4 bits per coefficient, 128 bytes per
   polynomial. *)
abstract theory Eta4T.

clone import BaseT.BaseT as B with
  op S.Eta = 4,
  theory R.Array_eta_enc <- Array128,
  theory R.WArray_eta_enc <- WArray128.
import S R.
import BitEncoding BitChunking.
import Round ZModQ Zq.

lemma Eta_val : Eta = 4 by done.

lemma truncateu_32_4E (w : W32.t) : BS_W32_W4_U.truncateu4 w = W4.bits2w (take 4 (W32.w2bits w)).
proof.
rewrite /truncateu4 W4.of_intE W32.to_uintE BS2Int.bs2int_mod //;congr.
have {1}-> : 4 = size (take 4 (w2bits w)) by rewrite size_take //.
by rewrite BS2Int.bs2intK.
qed.

(* Circuit spec *)

lemma ilog_Eta : ilog 2 (Eta + Eta) = 3 by rewrite Eta_val /=.

op error_polynomial_encode_lane(c : W32.t) : W4.t =
    BS_W32_W4_U.truncateu4 ((W32.of_int 4) + (-c)).

op valid_eta_bytes (a : W8.t Array128.t) =
    forall i, 0 <= i < 256 =>
     to_uint (W4.init (fun j => a.[(4*i+j) %/ 8].[(4*i+j) %% 8])) <= 2*Eta.

lemma BitPack_liftE (p : wpoly) :
  wpoly_srng Eta Eta p =>
    BitPack (lifts_wpoly p) Eta Eta
  = to_list (let mapped = BSWA_256u4.init (fun i => error_polynomial_encode_lane p.[i]) in
             BSWA_128u8.init (fun i => W8.init (fun j => mapped.[(i*8+j) %/ 4].[(i*8+j) %% 4]))).
proof.
have HEta := Eta_val.
move=> h @/BitPack; (pose l := ilog 2 _) => /=.
have Hlog := ilog_Eta.
have ? : size
  (flatten (map (fun (x : W32.t) => IntegerToBits (Eta - crepr (incoeff (to_sint x))) (l + 1)) (to_list p))) = 256*4.
+  rewrite  (size_flatten_ctt (l+1)).
  +  by move => x; rewrite mapP => Hx;elim Hx => xw /= [? ->]; rewrite  /IntegerToBits BS2Int.size_int2bs /#.
  by rewrite size_map /= size_to_list  /l /= Hlog //=.

rewrite /BitsToBytes !array256_mapE /=.
rewrite  -map_comp &(eq_sym) -map_comp /(\o) /=.
apply (eq_from_nth witness);1: by rewrite size_to_list /= size_map size_iota /#.
move => i; rewrite size_to_list => Hi.
rewrite get_to_list (nth_map witness) /=; 1: by rewrite size_iota /#.
rewrite wordP => j jb.
rewrite !initiE //= initiE 1:/# /= get_bits2w // nth_take // 1:/# nth_drop;2: by smt().
+ rewrite nth_iota /#.
rewrite (nth_flatten false (l+1)).
+ by rewrite allP => x;rewrite mapP => Hx;elim Hx => xw /= [? ->]; rewrite /IntegerToBits BS2Int.size_int2bs /#.
rewrite nth_iota 1:/#  (nth_map witness) /=; 1: by rewrite size_to_list /= /#.
rewrite /error_polynomial_encode_lane .
pose v:=p.[(i * 8 + j) %/ 4].
have -> : p.[(8 * i + j) %/ (l + 1)] = v by smt().
move: h => @/wpoly_srng /array256_allP /(_ v _) //= /=.
+ rewrite /to_list /mkseq mapP; exists ((i * 8 + j) %/ 4); smt(mem_iota).
move => h.
rewrite incoeffK_centered 1,2:/# truncateu_32_4E get_bits2w 1:/#.
rewrite nth_take 1,2:/# w2bits_int2bsE.
have  -> := BS2Int.int2bs_cat 4 32 (to_uint (W32.of_int 4 - v)) _;1:smt().
rewrite /IntegerToBits nth_cat ifT;1: by rewrite BS2Int.size_int2bs /#.
congr;2:smt().
congr;1:smt().
have := (W32.of_uintK (Eta- to_sint v)).
rewrite modz_small;1:by smt().
move => <-; rewrite -W32.of_intD';congr.
rewrite W32.of_intN;congr;1:smt().
rewrite /to_sint /smod /=.
case (2147483648 <= to_uint v) => ?;last by smt(W32.to_uintK pow2_32).
move : h; rewrite /to_sint /smod ifT //= => ?.
congr;rewrite to_uint_eq /= of_uintK /=;smt(W32.to_uint_cmp pow2_32).
qed.


lemma error_polynomial_encode_eta4 _a :
   hoare [ M.error_polynomial__encode_eta4 :
       polynomial = _a /\ wpoly_srng 4 4 _a
     ==>
       to_list res = BitPack (lifts_wpoly _a) Eta Eta
       /\ valid_eta_bytes res
   ].
have HEta := Eta_val.
proc;inline * => /=.
proc change 1 : { temp <- W64.of_int 4097;}; 1: by auto.
proc change 2 : { shift <- zeroextu256 temp; }.
+ auto => &1 &2 ->; rewrite /VMOV_64 zeroextu256E zeroextu256E.
  rewrite wordP => i ib.
  rewrite pack2E pack2E pack4E initiE 1:/# /= initiE 1:/# /= initiE 1:/# /= initiE 1:/# /=.
  case (i %/ 64 = 0) => ?; 1: by rewrite ifT 1:/# initiE 1:/# /= get_of_list /#.
  case (i %/ 128 = 0) => ?; 2: by auto.
  rewrite initiE 1:/# /= get_of_list 1:/#.
  by have -> /= : (i %% 128 %/ 64) = 1 by smt().
proc change 5 : { eta_0 <- zeroextu256 temp; }.
+ auto => &1 &2 ->; rewrite /VMOV_64 zeroextu256E zeroextu256E.
  rewrite wordP => i ib.
  rewrite pack2E pack2E pack4E initiE 1:/# /= initiE 1:/# /= initiE 1:/# /= initiE 1:/# /=.
  case (i %/ 64 = 0) => ?; 1: by rewrite ifT 1:/# initiE 1:/# /= get_of_list /#.
  case (i %/ 128 = 0) => ?; 2: by auto.
  rewrite initiE 1:/# /= get_of_list 1:/#.
  by have -> /= : (i %% 128 %/ 64) = 1 by smt().

proc change ^while.1 : { c0 <- if (0 <= input_offset*8 <= 32*256-256)
                                then BSWAS_256u32_256.sliceget polynomial (input_offset*8)
                                else get256_direct (WArray1024.init32 (fun (i_0 : int) => polynomial.[i_0])) input_offset ;}.
                + auto => /> &2.
                  case (0 <= input_offset{2} * 8 <= 7936); last by auto.
                  by move => ?; rewrite BSWAS_256u32_256_slicegetE /#.
proc change ^while.4 : { c1 <- if (0 <= input_offset*8 <= 32*256-256)
                                then BSWAS_256u32_256.sliceget polynomial (input_offset*8)
                                else get256_direct (WArray1024.init32 (fun (i_0 : int) => polynomial.[i_0])) input_offset ;}.
                + auto => /> &2.
                  case (0 <= input_offset{2} * 8 <= 7936); last by auto.
                  by move => ?; rewrite BSWAS_256u32_256_slicegetE /#.
proc change ^while.7 : { c2 <- if (0 <= input_offset*8 <= 32*256-256)
                                then BSWAS_256u32_256.sliceget polynomial (input_offset*8)
                                else get256_direct (WArray1024.init32 (fun (i_0 : int) => polynomial.[i_0])) input_offset ;}.
                + auto => /> &2.
                  case (0 <= input_offset{2} * 8 <= 7936); last by auto.
                  by move => ?; rewrite BSWAS_256u32_256_slicegetE /#.
proc change ^while.10 : { c3 <- if (0 <= input_offset*8 <= 32*256-256)
                                 then BSWAS_256u32_256.sliceget polynomial (input_offset*8)
                                 else get256_direct (WArray1024.init32 (fun (i_0 : int) => polynomial.[i_0])) input_offset ;}.
                + auto => /> &2.
                  case (0 <= input_offset{2} * 8 <= 7936); last by auto.
                  by move => ?; rewrite BSWAS_256u32_256_slicegetE /#.
proc change ^while.13 : { c4 <- if (0 <= input_offset*8 <= 32*256-256)
                                 then BSWAS_256u32_256.sliceget polynomial (input_offset*8)
                                 else get256_direct (WArray1024.init32 (fun (i_0 : int) => polynomial.[i_0])) input_offset ;}.
                + auto => /> &2.
                  case (0 <= input_offset{2} * 8 <= 7936); last by auto.
                  by move => ?; rewrite BSWAS_256u32_256_slicegetE /#.
proc change ^while.16 : { c5 <- if (0 <= input_offset*8 <= 32*256-256)
                                 then BSWAS_256u32_256.sliceget polynomial (input_offset*8)
                                 else get256_direct (WArray1024.init32 (fun (i_0 : int) => polynomial.[i_0])) input_offset ;}.
                + auto => /> &2.
                  case (0 <= input_offset{2} * 8 <= 7936); last by auto.
                  by move => ?; rewrite BSWAS_256u32_256_slicegetE /#.
proc change ^while.19 : { c6 <- if (0 <= input_offset*8 <= 32*256-256)
                                 then BSWAS_256u32_256.sliceget polynomial (input_offset*8)
                                 else get256_direct (WArray1024.init32 (fun (i_0 : int) => polynomial.[i_0])) input_offset ;}.
                + auto => /> &2.
                  case (0 <= input_offset{2} * 8 <= 7936); last by auto.
                  by move => ?; rewrite BSWAS_256u32_256_slicegetE /#.
proc change ^while.22 : { c7 <- if (0 <= input_offset*8 <= 32*256-256)
                                 then BSWAS_256u32_256.sliceget polynomial (input_offset*8)
                                 else get256_direct (WArray1024.init32 (fun (i_0 : int) => polynomial.[i_0])) input_offset ;}.
                + auto => /> &2.
                  case (0 <= input_offset{2} * 8 <= 7936); last by auto.
                  by move => ?; rewrite BSWAS_256u32_256_slicegetE /#.

proc change ^while.36 : {encoded <- if (0 <= output_offset*8 <= 8*128-256)
                                     then BSWAS_128u8_256.sliceset encoded (output_offset*8) c0
                                     else Array128.init (get8 (set256_direct (WArray128.init8 (fun (i_0 : int) => encoded.[i_0])) output_offset c0));}.
               + auto => /> &2.
                 case (0 <= output_offset{2} * 8 <= 768); last by auto.
                 by move => ?; rewrite BSWAS_128u8_256_slicesetE /#.

unroll for ^while.
cfold 8.
wp -2.
conseq (:
  List.all (fun i =>
    W32.of_int (-4) \sle _a.[i] /\ _a.[i] \sle W32.of_int 4) (iotared 0 256)
  /\ _a = polynomial  ==>
  (List.all (fun i => (W4.init (fun j => encoded.[(4*i+j) %/ 8].[(4*i+j) %% 8])) \ule W4.of_int 8) (iotared 0 256)) /\
  encoded = let mapped = BSWA_256u4.init (fun i => error_polynomial_encode_lane _a.[i]) in
  BSWA_128u8.init (fun i => W8.init (fun j => mapped.[(i*8+j) %/ 4].[(i*8+j) %% 4])));last by circuit. 

+ move => &hr [<- +]; rewrite iotaredE /wpoly_srng allP /= => Hrng.
  rewrite /(\sle) allP => x; rewrite mem_iota /= => Hx.
  by rewrite !of_sintK /= /smod /= /#. 

+ move => &hr [<- Hrng] encoded; rewrite iotaredE allP /= => [# H1 H2].
  split; 1: by rewrite H2 BitPack_liftE /#.
  rewrite /valid_eta_bytes => k kb.
  have := H1 k _; 1: by smt(mem_iota).
  by rewrite /(\ule) /= Eta_val /=.
qed.

lemma error_polynomial_encode _a :
   hoare [ M.error_polynomial__encode :
       polynomial = _a /\ wpoly_srng 4 4 _a
     ==>
       to_list res = BitPack (lifts_wpoly _a) Eta Eta
       /\ valid_eta_bytes res
   ].
proof. by proc; rcondf 1; [auto | ecall (error_polynomial_encode_eta4 _a); auto]. qed.

op error_polynomial_decode_lane(c : W4.t) : W32.t =
    ((W32.of_int 4) + (-(BS_W32_W4_U.zeroextu32 c))).

lemma BitUnack_liftE (bytes : W8.t Array128.t) :
    BitUnpack (to_list bytes) Eta Eta
  =
  (map (fun (w : W32.t) => incoeff (to_sint w))
     (BSWA_256u32.init
        (fun (i : int) =>
           error_polynomial_decode_lane
             (W4.init (fun (j : int) => bytes.[(4 * i + j) %/ 8].[(4 * i + j) %% 8]))))).
proof.
have HEta := Eta_val.
move=>  @/BitUnpack /=; rewrite tP => i ib.
rewrite initiE 1:// mapiE //= initiE 1:/# /=.
pose l1 := List.map _ _.
have sl1 : size l1 = n.
+   rewrite /l1;rewrite !size_map size_iota ilog_Eta /= /BytesToBits.
  rewrite (EclibExtra.size_flatten' 8);1: by smt(mapP W8.size_w2bits').
  by rewrite size_map size_to_list /= /#.
rewrite (nth_map []) /=.
+ rewrite size_chunk ilog_Eta //=.
  rewrite /BytesToBits.
  rewrite (EclibExtra.size_flatten' 8);1: by smt(mapP W8.size_w2bits').
  by rewrite size_map size_to_list /= /#.
congr; rewrite  /error_polynomial_decode_lane.
rewrite ilog_Eta /= /zeroextu32.
rewrite nth_chunk // 1:/#.
+ rewrite /BytesToBits.
  rewrite (EclibExtra.size_flatten' 8);1: by smt(mapP W8.size_w2bits').
  by rewrite size_map size_to_list /= /#.
have  := BS2Int.bs2int_le2Xs ((take 4 (drop (4 * i) (BytesToBits (to_list bytes))))).
+ rewrite size_take // size_drop 1:/# /max /= (EclibExtra.size_flatten' 8);1: by smt(mapP W8.size_w2bits').
  rewrite !size_map !size_iota /max /=.
  pose ll := if _ then _ else _.
  have -> /= : ll = 4;1: by smt().
rewrite /BitsToInteger .
pose p := BS2Int.bs2int  (take 4 (drop (4 * i) (BytesToBits (to_list bytes)))) .
move => ?.
have ? : 0 <= p by smt(BS2Int.bs2int_ge0).
have <- : p = to_uint (W4.init (fun (j : int) => bytes.[(4 * i + j) %/ 8].[(4 * i + j) %% 8])); last by have /= :=  W32.to_sintK_small (4 - p); smt().
rewrite /to_uint /p;congr.
apply (eq_from_nth false).
+ rewrite size_take // size_drop 1:/# size_w2bits' /BytesToBits.
  rewrite (EclibExtra.size_flatten' 8);1: by smt(mapP W8.size_w2bits').
  by rewrite size_map size_to_list /= /#.
move => k kb.
have ? : size (take 4 (drop (4 * i) (BytesToBits (to_list bytes)))) = 4.
+ rewrite size_take // size_drop 1:/# /BytesToBits.
  rewrite (EclibExtra.size_flatten' 8);1: by smt(mapP W8.size_w2bits').
  by rewrite size_map size_to_list /= /#.
rewrite nth_take 1,2:/# nth_drop 1,2:/# /BytesToBits.
rewrite (nth_flatten false 8).
+ rewrite allP => j /=.
  rewrite mapP => Hx;elim Hx;smt(W8.size_w2bits').
rewrite (nth_map witness) /=; 1: by rewrite size_to_list /#.
by rewrite initiE 1:/# /=.
qed.


lemma error_polynomial_decode_eta4 _a :
   hoare [ M.error_polynomial__decode_eta4 :
       encoded = _a /\ valid_eta_bytes _a
     ==>
       lifts_wpoly res = BitUnpack (to_list _a) Eta Eta
       /\ wpoly_srng Eta Eta res
   ].
proc => /=.
proc change 1 : { temp <- W64.of_int 15;}; 1: by auto.
proc change 2 : { mask <- zeroextu256 temp; }.
+ auto => &1 &2 [#??->]; rewrite /VMOV_64 zeroextu256E zeroextu256E.
  rewrite wordP => i ib.
  rewrite pack2E pack2E pack4E initiE 1:/# /= initiE 1:/# /= initiE 1:/# /= initiE 1:/# /=.
  case (i %/ 64 = 0) => ?; 1: by rewrite ifT 1:/# initiE 1:/# /= get_of_list /#.
  case (i %/ 128 = 0) => ?; 2: by auto.
  rewrite initiE 1:/# /= get_of_list 1:/#.
  by have -> /= : (i %% 128 %/ 64) = 1 by smt().
proc change 5 : { eta_0 <- zeroextu256 temp; }.
+ auto => &1 &2 [# ??->]; rewrite /VMOV_64 zeroextu256E zeroextu256E.
  rewrite wordP => i ib.
  rewrite pack2E pack2E pack4E initiE 1:/# /= initiE 1:/# /= initiE 1:/# /= initiE 1:/# /=.
  case (i %/ 64 = 0) => ?; 1: by rewrite ifT 1:/# initiE 1:/# /= get_of_list /#.
  case (i %/ 128 = 0) => ?; 2: by auto.
  rewrite initiE 1:/# /= get_of_list 1:/#.
  by have -> /= : (i %% 128 %/ 64) = 1 by smt().
(* the reads and writes are slices of the arrays *)
proc change ^while.1 : {
  coefficients <- VPBROADCAST_8u32
    (if 0 <= 4 * i * 8 <= 8 * 128 - 32
     then BSWAS_128u8_32.sliceget encoded (4 * i * 8)
     else get32_direct (WArray128.init8 (fun i_0 => encoded.[i_0])) (4 * i)); }.
+ auto => /> &2; case: (0 <= 4 * i{2} * 8 <= 8 * 128 - 32) => h; 2: by rewrite ifF.
  by rewrite ifT // -BSWAS_128u8_32_slicegetE.
proc change ^while.5 : {
  decoded <-
    if 0 <= 32 * i * 8 <= 32 * 256 - 256
    then BSWAS_256u32_256.sliceset decoded (32 * i * 8) coefficients
    else Array256.init (get32 (set256_direct
           (WArray1024.init32 (fun i_0 => decoded.[i_0])) (32 * i) coefficients)); }.
+ auto => /> &2; case: (0 <= 32 * i{2} * 8 <= 32 * 256 - 256) => h; 2: by rewrite ifF.
  by rewrite ifT // BSWAS_256u32_256_slicesetE.
(* the offsets are constants once the loop is unrolled *)
cfold ^inc<-; unroll for ^while; wp -2.

conseq (_: encoded = _a /\
    List.all (fun i => (W4.init (fun j => encoded.[(4*i+j) %/ 8].[(4*i+j) %% 8])) \ule W4.of_int 8) (iotared 0 256)
        ==>
    List.all (fun i =>
    W32.of_int (-4) \sle decoded.[i] /\ decoded.[i] \sle W32.of_int 4) (iotared 0 256) /\
    decoded = BSWA_256u32.init (fun i => error_polynomial_decode_lane (W4.init (fun j =>
               _a.[(4*i+j) %/ 8].[(4*i+j) %% 8])))); last by simplify;circuit.

+ move => &hr; rewrite iotaredE /valid_eta_bytes Eta_val /= => [#-> H] /=.
  by rewrite allP => k; rewrite mem_iota /= /(\ule) /=  => ?; rewrite H /#. 
               
move=> &hr [# <- Hvalid decoded [H Hdecoded]]; split.

- (* Part 1: lifts_wpoly = BitUnpack *)
  rewrite /lifts_wpoly /=; apply (inj_eq Array256.to_list Array256.to_list_inj).
  by rewrite Hdecoded BitUnack_liftE ~-1:// !array256_mapE; do 2!congr => //.
- (* Part 2: wpoly_srng Eta Eta res *)
  rewrite /wpoly_srng allP Eta_val => w Hw /=.
  have := H; rewrite iotaredE allP => HH; have /= := HH w _; 1: by smt(mem_iota).
  by rewrite /(\sle) /= !of_sintK /smod /= /#.
qed.

lemma error_polynomial_decode _a :
   hoare [ M.error_polynomial__decode :
       encoded = _a /\ valid_eta_bytes _a
     ==>
       lifts_wpoly res = BitUnpack (to_list _a) Eta Eta
       /\ wpoly_srng Eta Eta res
   ].
proof. by proc; rcondf 1; [auto | ecall (error_polynomial_decode_eta4 _a); auto]. qed.

lemma error_polynomial_encode_ll : islossless M.error_polynomial__encode.
proof.
proc; rcondf 1; 1: by auto.
inline *; wp.
while (0 <= output_offset <= 128 /\ output_offset %% 32 = 0) (128 - output_offset); auto => /> /#.
qed.

lemma error_polynomial_decode_ll : islossless M.error_polynomial__decode.
proof.
proc; rcondf 1; 1: by auto.
inline *; wp.
by while true (inc - i); auto => /> /#.
qed.

(* -------------------------------------------------------------------- *)
(* The hypotheses of ErrorPolynomialT, for these sets                   *)
(* -------------------------------------------------------------------- *)

(* the generic validity of an encoding, on 4 bits per coefficient *)
lemma valid_eta4E (a : W8.t Array128.t) :
  (forall i, 0 <= i < 256 =>
     BS2Int.bs2int (mkseq (fun j => a.[(4 * i + j) %/ 8].[(4 * i + j) %% 8]) 4) <= 2 * 4)
  <=> valid_eta_bytes a.
proof.
rewrite /valid_eta_bytes /=.
have E : forall (f : int -> bool), to_uint (W4.init f) = BS2Int.bs2int (mkseq f 4).
+ move=> f; rewrite W4.to_uintE; congr.
  apply (eq_from_nth false); rewrite W4.size_w2bits'.
  + by rewrite size_mkseq.
  by move=> j hj; rewrite W4.get_w2bits W4.initiE // nth_mkseq.
by split => H i hi; [rewrite E | rewrite -E]; apply H.
qed.

clone ErrorPolynomialT.ErrorPolynomialT as EP with theory B <- B
proof *.
realize error_polynomial_encode.
move=> _a; conseq (error_polynomial_encode _a) => //.
by move=> &hr _ r [-> /valid_eta4E H].
qed.
realize error_polynomial_decode.
move=> _a; conseq (error_polynomial_decode _a) => //.
by move=> &hr [-> H]; rewrite -valid_eta4E.
qed.
realize error_polynomial_encode_ll by exact error_polynomial_encode_ll.
realize error_polynomial_decode_ll by exact error_polynomial_decode_ll.

end Eta4T.
