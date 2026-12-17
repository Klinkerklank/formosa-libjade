require import AllCore List Int IntDiv CoreMap Real Number Ring StdOrder BitEncoding.
from Jasmin require import JModel_x86.
from JazzEC require import Array256 Array128 Array32 Array16.
require import MLKEMFCLib.
require import AVX2_Ops.
require import Montgomery16 W16extra.
require NttKem.
from Spec require import GFq Rq Serialization Correctness.
require import JkemConstants.
require BaseT MLKEM_ntt_levelsT MLKEM_ntt_avx2T MLKEM_invntt_levelsT MLKEM_invntt_avx2T MLKEM_basemul_avx2T.

abstract theory NTT_avx2_polyT.

clone import BaseT.BaseT as B.
import R.
clone import MLKEM_ntt_levelsT.MLKEM_ntt_levelsT as MLKEM_ntt_levels with theory B <- B.
clone import MLKEM_ntt_avx2T.MLKEM_ntt_avx2T as MLKEM_ntt_avx2 with theory B <- B, theory MLKEM_ntt_levels <- MLKEM_ntt_levels.
clone import MLKEM_invntt_levelsT.MLKEM_invntt_levelsT as MLKEM_invntt_levels with theory B <- B, theory MLKEM_ntt_levels <- MLKEM_ntt_levels.
clone import MLKEM_invntt_avx2T.MLKEM_invntt_avx2T as MLKEM_invntt_avx2 with theory B <- B, theory MLKEM_ntt_levels <- MLKEM_ntt_levels, theory MLKEM_ntt_avx2 <- MLKEM_ntt_avx2, theory MLKEM_invntt_levels <- MLKEM_invntt_levels.
clone import MLKEM_basemul_avx2T.MLKEM_basemul_avx2T as MLKEM_basemul_avx2 with theory B <- B, theory MLKEM_ntt_levels <- MLKEM_ntt_levels, theory MLKEM_ntt_avx2 <- MLKEM_ntt_avx2.

import Zq IntOrder BitReverse.

abbrev nttpack_idx = Array256.of_list witness
  [0; 16; 32; 48; 64; 80; 96; 112; 1; 17; 33; 49; 65; 81; 97; 113;
   2; 18; 34; 50; 66; 82; 98; 114; 3; 19; 35; 51; 67; 83; 99; 115;
   4; 20; 36; 52; 68; 84; 100; 116; 5; 21; 37; 53; 69; 85; 101; 117;
   6; 22; 38; 54; 70; 86; 102; 118; 7; 23; 39; 55; 71; 87; 103; 119;
   8; 24; 40; 56; 72; 88; 104; 120; 9; 25; 41; 57; 73; 89; 105; 121;
   10; 26; 42; 58; 74; 90; 106; 122; 11; 27; 43; 59; 75; 91; 107; 123;
   12; 28; 44; 60; 76; 92; 108; 124; 13; 29; 45; 61; 77; 93; 109; 125;
   14; 30; 46; 62; 78; 94; 110; 126; 15; 31; 47; 63; 79; 95; 111; 127;
   128; 144; 160; 176; 192; 208; 224; 240; 129; 145; 161; 177; 193; 209; 225; 241;
   130; 146; 162; 178; 194; 210; 226; 242; 131; 147; 163; 179; 195; 211; 227; 243;
   132; 148; 164; 180; 196; 212; 228; 244; 133; 149; 165; 181; 197; 213; 229; 245;
   134; 150; 166; 182; 198; 214; 230; 246; 135; 151; 167; 183; 199; 215; 231; 247;
   136; 152; 168; 184; 200; 216; 232; 248; 137; 153; 169; 185; 201; 217; 233; 249;
   138; 154; 170; 186; 202; 218; 234; 250; 139; 155; 171; 187; 203; 219; 235; 251;
   140; 156; 172; 188; 204; 220; 236; 252; 141; 157; 173; 189; 205; 221; 237; 253;
   142; 158; 174; 190; 206; 222; 238; 254; 143; 159; 175; 191; 207; 223; 239; 255].

abbrev nttunpack_idx = Array256.of_list witness
  [0; 8; 16; 24; 32; 40; 48; 56; 64; 72; 80; 88; 96; 104; 112; 120;
   1; 9; 17; 25; 33; 41; 49; 57; 65; 73; 81; 89; 97; 105; 113; 121;
   2; 10; 18; 26; 34; 42; 50; 58; 66; 74; 82; 90; 98; 106; 114; 122;
   3; 11; 19; 27; 35; 43; 51; 59; 67; 75; 83; 91; 99; 107; 115; 123;
   4; 12; 20; 28; 36; 44; 52; 60; 68; 76; 84; 92; 100; 108; 116; 124;
   5; 13; 21; 29; 37; 45; 53; 61; 69; 77; 85; 93; 101; 109; 117; 125;
   6; 14; 22; 30; 38; 46; 54; 62; 70; 78; 86; 94; 102; 110; 118; 126;
   7; 15; 23; 31; 39; 47; 55; 63; 71; 79; 87; 95; 103; 111; 119; 127;
   128; 136; 144; 152; 160; 168; 176; 184; 192; 200; 208; 216; 224; 232; 240; 248;
   129; 137; 145; 153; 161; 169; 177; 185; 193; 201; 209; 217; 225; 233; 241; 249;
   130; 138; 146; 154; 162; 170; 178; 186; 194; 202; 210; 218; 226; 234; 242; 250;
   131; 139; 147; 155; 163; 171; 179; 187; 195; 203; 211; 219; 227; 235; 243; 251;
   132; 140; 148; 156; 164; 172; 180; 188; 196; 204; 212; 220; 228; 236; 244; 252;
   133; 141; 149; 157; 165; 173; 181; 189; 197; 205; 213; 221; 229; 237; 245; 253;
   134; 142; 150; 158; 166; 174; 182; 190; 198; 206; 214; 222; 230; 238; 246; 254;
   135; 143; 151; 159; 167; 175; 183; 191; 199; 207; 215; 223; 231; 239; 247; 255].

op nttpack (rp : 'a Array256.t) : ('a Array256.t) = Array256.init (fun i => rp.[nttpack_idx.[i]])
axiomatized by nttpackE.

op nttunpack (rp: 'a Array256.t) : ('a Array256.t) = Array256.init (fun i => rp.[nttunpack_idx.[i]])
axiomatized by nttunpackE.

lemma nttpack_idxK : all (fun i => nttpack_idx.[nttunpack_idx.[i]] = i) (iota_ 0 256)
by rewrite -iotaredE /=.

lemma nttunpack_idxK : all (fun i => nttunpack_idx.[nttpack_idx.[i]] = i) (iota_ 0 256)
by rewrite -iotaredE /=.

(* the permutation of nttunpack on one half *)
op perm128 ['a] (p: int list) (a: 'a Array128.t): 'a Array128.t =
 Array128.init (fun i=> a.[nth witness p i]).

op perm_nttunpack128 : int list =
  [0;8;16;24;32;40;48;56;64;72;80;88;96;104;112;120;
  1;9;17;25;33;41;49;57;65;73;81;89;97;105;113;121;
  2;10;18;26;34;42;50;58;66;74;82;90;98;106;114;122;
  3;11;19;27;35;43;51;59;67;75;83;91;99;107;115;123;
  4;12;20;28;36;44;52;60;68;76;84;92;100;108;116;124;
  5;13;21;29;37;45;53;61;69;77;85;93;101;109;117;125;
  6;14;22;30;38;46;54;62;70;78;86;94;102;110;118;126;
  7;15;23;31;39;47;55;63;71;79;87;95;103;111;119;127]
  axiomatized by perm_nttunpack128E.

op nttunpack128 ['a] (rp : 'a Array128.t) : 'a Array128.t = perm128 perm_nttunpack128 rp.

(* the scaling of a polynomial by a constant *)
abbrev mul1x256 (y: coeff): coeff Array256.t -> coeff Array256.t =
 Array256.map (( *) y).

lemma nttpackK: cancel nttpack<:'a> nttunpack<:'a>.
proof.
  rewrite /cancel => x.
  rewrite /nttunpack /nttpack.
  rewrite -ext_eq_all /all_eq //=.
qed.

lemma nttunpackK: cancel nttunpack<:'a> nttpack<:'a>.
proof.
  rewrite /cancel => x.
  rewrite /nttunpack /nttpack.
  rewrite -ext_eq_all /all_eq //=.
qed.

lemma all_iota P (v : 'a Array256.t) : 
   Array256.all P v <=> all P (map (fun i => v.[i]) (iotared 0 256)).
rewrite iotaredE all_map /= /preim /= /#.
qed.

lemma nttpack_bnd : 
  all (fun x => 0 <= x < 256) nttpack_idx by rewrite all_iota /=.

lemma nttunpack_bnd : 
  all (fun x => 0 <= x < 256) nttunpack_idx by rewrite all_iota /=.

lemma nttpack_pred (v : 'a Array256.t) P: 
   (all P (nttpack v)) <=>
   (all P v).
rewrite /nttpack /=; split.
+ rewrite all_iota /=;smt(Array256.initiE Array256.allP).
rewrite allP all_iota /= /#.
qed.

lemma nttunpack_pred (v : 'a Array256.t) P: 
   (all P (nttunpack v)) <=>
   (all P v).
rewrite /nttunpack /=; split.
+ rewrite all_iota /=;smt(Array256.initiE Array256.allP).
rewrite allP all_iota /= /#.
qed.

lemma map_pack (p : 'a Array256.t) (f : 'a -> 'b) : nttpack (Array256.map f p) = map f (nttpack p).
rewrite /nttpack !mapE.
rewrite tP => k kb; rewrite !initiE //=.
pose a:= nttpack_idx.[k].
rewrite !initiE //=. smt(nttpack_bnd Array256.allP).
qed.

lemma map_unpack (p : 'a Array256.t) (f : 'a -> 'b) : nttunpack (Array256.map f p) = map f (nttunpack p).
rewrite /nttunpack !mapE.
rewrite tP => k kb; rewrite !initiE //=.
pose a:= nttunpack_idx.[k].
rewrite !initiE //=. smt(nttunpack_bnd Array256.allP).
qed.

lemma pack_ext_eq (p q : 'a Array256.t):
     nttpack p = nttpack q <=> p = q.
rewrite /nttpack; split;rewrite tP.
+ move => H. rewrite tP => k kb. 
  move : (H (nttunpack_idx.[k]) _).  smt(nttunpack_bnd Array256.allP).
  pose a:= nttunpack_idx.[k].
  rewrite !initiE //=; 1,2: smt(nttunpack_bnd Array256.allP).
  have hidx := nttpack_idxK; rewrite -MLKEM_ntt_levels.allP_range in hidx.
  by rewrite /a (hidx k kb).
move => H. rewrite tP => k kb. 
  move : (H (nttunpack_idx.[k]) _).  smt(nttunpack_bnd Array256.allP).
  rewrite !initiE //=; 1: smt(nttpack_bnd Array256.allP).
qed.

lemma unpack_ext_eq (p q : 'a Array256.t) :
     nttunpack p = nttunpack q <=> p = q.
rewrite /nttpack; split;rewrite tP.
+ move => H. rewrite tP => k kb. 
  move : (H (nttpack_idx.[k]) _).  smt(nttpack_bnd Array256.allP).
  pose a:= nttpack_idx.[k].
  rewrite /nttunpack !initiE //=; 1,2: smt(nttpack_bnd Array256.allP).
  have hidx := nttunpack_idxK; rewrite -MLKEM_ntt_levels.allP_range in hidx.
  by rewrite /a (hidx k kb).
move => H. rewrite tP => k kb. 
  move : (H (nttpack_idx.[k]) _).  smt(nttpack_bnd Array256.allP).
  rewrite /nttunpack !initiE //=; 1: smt(nttunpack_bnd Array256.allP).
qed.

lemma pack_bounds (p : W16.t Array256.t) l h:
     (forall i, 0 <= i < 256 => l <= to_sint p.[i] < h) => (forall i, 0<=i<256 => l <= to_sint (nttpack p).[i] < h).
move => Hi k.
move : (nttpack_pred p (fun x => l <= W16.to_sint x < h)); rewrite !allP /= => H.
move : H => [H1 H2]. 
move : (H2 Hi). smt().
qed.

(* FIXME: MERGE W/ pack_bounds *)
lemma pack_boundsi (p : ipoly) l h:
     (forall i, 0 <= i < 256 => l <= p.[i] < h) => (forall i, 0 <= i < 256 => l <= (nttpack p).[i] < h).
proof.
  move => Hi k.
  move : (nttpack_pred p (fun x => l <= x < h)); rewrite !allP /= => H.
  move : H => [H1 H2].
  move : (H2 Hi). smt().
qed.

lemma unpack_bounds (p : W16.t Array256.t) l h:
     (forall i, 0 <= i < 256 => l <= to_sint p.[i] < h) => (forall i, 0<=i<256 => l <= to_sint (nttunpack p).[i] < h).
proof.
  move => Hi k.
  move : (nttunpack_pred p (fun x => l <= W16.to_sint x < h)); rewrite !allP /= => H.
  move : H => [H1 H2].
  move : (H2 Hi). smt().
qed.

(* FIXME: MERGE W/ unpack_bounds *)
lemma unpack_boundsi (p : ipoly) l h:
     (forall i, 0 <= i < 256 => l <= p.[i] < h) => (forall i, 0 <= i < 256 => l <= (nttunpack p).[i] < h).
proof.
  move => Hi k.
  move : (nttunpack_pred p (fun x => l <= x < h)); rewrite !allP /= => H.
  move : H => [H1 H2].
  move : (H2 Hi). smt().
qed.

lemma pack128_bounds (p: W16.t Array256.t) k l h:
      0 <= k < 3 => (forall i, 0 <= i < 128 * k => l <= to_sint p.[i] < h) => (forall i, 0 <= i < 128 * k => l <= to_sint (nttpack p).[i] < h).
proof.
  rewrite andabP => /(mem_iota 0 3 k).
  move : k.
  rewrite -(List.allP (fun x => (forall (i : int), 0 <= i && i < 128 * x => l <= to_sint p.[i] && to_sint p.[i] < h) =>
                                (forall (i : int), 0 <= i && i < 128 * x => l <= to_sint (nttpack p).[i] && to_sint (nttpack p).[i] < h))).
  rewrite -iotaredE //=.
  do split; first by smt(@Logic).
    + move => Hi i.
      rewrite andabP => /(mem_iota 0 128 i).
      move : i.
      rewrite -(List.allP (fun i => l <= to_sint (nttpack p).[i] && to_sint (nttpack p).[i] < h)).
      rewrite -iotaredE /=.
      rewrite /nttpack initiE 1:// /=.
      by do (rewrite Hi 1://=).
    + apply pack_bounds.
qed.

lemma unpack128_bounds (p: W16.t Array256.t) k l h:
      0 <= k < 3 => (forall i, 0 <= i < 128 * k => l <= to_sint p.[i] < h) => (forall i, 0 <= i < 128 * k => l <= to_sint (nttunpack p).[i] < h).
proof.
  rewrite andabP => /(mem_iota 0 3 k).
  move : k.
  rewrite -(List.allP (fun x => (forall (i : int), 0 <= i && i < 128 * x => l <= to_sint p.[i] && to_sint p.[i] < h) =>
                                (forall (i : int), 0 <= i && i < 128 * x => l <= to_sint (nttunpack p).[i] && to_sint (nttunpack p).[i] < h))).
  rewrite -iotaredE //=.
  do split; first by smt(@Logic).
    + move => Hi i.
      rewrite andabP => /(mem_iota 0 128 i).
      move : i.
      rewrite -(List.allP (fun i => l <= to_sint (nttunpack p).[i] && to_sint (nttunpack p).[i] < h)).
      rewrite -iotaredE /=.
      rewrite /nttunpack initiE 1:// /=.
      by do (rewrite Hi 1://=).
    + apply unpack_bounds.
qed.

lemma pack128_boundsi (p: ipoly) k l h:
      0 <= k < 3 => (forall i, 0 <= i < 128 * k => l <= p.[i] < h) => (forall i, 0 <= i < 128 * k => l <= (nttpack p).[i] < h).
proof.
  rewrite andabP => /(mem_iota 0 3 k).
  move : k.
  rewrite -(List.allP (fun x => (forall (i : int), 0 <= i && i < 128 * x => l <= p.[i] && p.[i] < h) =>
                                (forall (i : int), 0 <= i && i < 128 * x => l <= (nttpack p).[i] && (nttpack p).[i] < h))).
  rewrite -iotaredE //=.
  do split; first by smt(@Logic).
    + move => Hi i.
      rewrite andabP => /(mem_iota 0 128 i).
      move : i.
      rewrite -(List.allP (fun i => l <= (nttpack p).[i] && (nttpack p).[i] < h)).
      rewrite -iotaredE /=.
      rewrite /nttpack initiE 1:// /=.
      by do (rewrite Hi 1://=).
    + apply pack_boundsi.
qed.

lemma unpack128_boundsi (p: ipoly) k l h:
      0 <= k < 3 => (forall i, 0 <= i < 128 * k => l <= p.[i] < h) => (forall i, 0 <= i < 128 * k => l <= (nttunpack p).[i] < h).
proof.
  rewrite andabP => /(mem_iota 0 3 k).
  move : k.
  rewrite -(List.allP (fun x => (forall (i : int), 0 <= i && i < 128 * x => l <= p.[i] && p.[i] < h) =>
                                (forall (i : int), 0 <= i && i < 128 * x => l <= (nttunpack p).[i] && (nttunpack p).[i] < h))).
  rewrite -iotaredE //=.
  do split; first by smt(@Logic).
    + move => Hi i.
      rewrite andabP => /(mem_iota 0 128 i).
      move : i.
      rewrite -(List.allP (fun i => l <= (nttunpack p).[i] && (nttunpack p).[i] < h)).
      rewrite -iotaredE /=.
      rewrite /nttunpack initiE 1:// /=.
      by do (rewrite Hi 1://=).
    + apply unpack_boundsi.
qed.

lemma nttpack_inbounds: forall k, 0 <= k < 256 => 0 <= nttpack_idx.[k] && nttpack_idx.[k] < 256.
proof.
  apply (Array256.allP _ (fun x => 0 <= x && x < 256)).
  rewrite /Array256.all -iotaredE //=.
qed.

lemma nttunpack_inbounds: forall k, 0 <= k < 256 => 0 <= nttunpack_idx.[k] && nttunpack_idx.[k] < 256.
proof.
  apply (Array256.allP _ (fun x => 0 <= x && x < 256)).
  rewrite /Array256.all -iotaredE //=.
qed.

lemma nttpack128_bounds: forall k, 0 <= k < 256 => (k %/ 128) * 128 <= nttpack_idx.[k] && nttpack_idx.[k] < (k %/ 128) * 128 + 128.
proof.
  move => k.
  rewrite andabP => /(mem_iota 0 256 k).
  move : k.
  rewrite -(List.allP (fun x => (x %/ 128) * 128 <= nttpack_idx.[x] && nttpack_idx.[x] < (x %/ 128) * 128 + 128) _).
  rewrite -iotaredE //=.
qed.

lemma nttunpack128_bounds: forall k, 0 <= k < 256 => (k %/ 128) * 128 <= nttunpack_idx.[k] && nttunpack_idx.[k] < (k %/ 128) * 128 + 128.
proof.
  move => k.
  rewrite andabP => /(mem_iota 0 256 k).
  move : k.
  rewrite -(List.allP (fun x => (x %/ 128) * 128 <= nttunpack_idx.[x] && nttunpack_idx.[x] < (x %/ 128) * 128 + 128) _).
  rewrite -iotaredE //=.
qed.

lemma lift_nttpack v : lift_array256 (nttpack v) = nttpack (lift_array256 v).
proof. 
rewrite tP => k kb.
rewrite /lift_array256 mapiE //=.
rewrite /nttpack !initiE //=.
pose a := nttpack_idx.[k].
smt(Array256.mapiE nttpack_bnd Array256.allP).
qed.

lemma lift_nttunpack v : lift_array256 (nttunpack v) = nttunpack (lift_array256 v).
proof. 
rewrite tP => k kb.
rewrite /lift_array256 mapiE //=.
rewrite /nttunpack !initiE //=.
pose a := nttunpack_idx.[k].
smt(Array256.mapiE nttunpack_bnd Array256.allP).
qed.

lemma lift256_nttunpack v :
  lift_array256 (nttunpack v) = nttunpack (lift_array256 v).
rewrite /lift_array256 /nttunpack tP => k kb.
rewrite mapiE //= initiE //=.
pose a:= nttunpack_idx.[k].
rewrite initiE //= mapiE //=. smt(nttunpack_bnd Array256.allP).
qed.

(* -------------------------------------------------------------------- *)
(* The base multiplication, from MLKEM_basemul_avx2                     *)
lemma poly_basemul_body_ll : islossless M.__poly_basemul_body.
proof.
proc; while (0 <= i <= 8) (8 - i); first by move=> z; inline *; auto => /#.
by auto => /#.
qed.

lemma poly_basemul_ll : islossless M._poly_basemul.
proof. by proc; call poly_basemul_body_ll. qed.

lemma poly_basemul_acc_ll : islossless M._poly_basemul_acc.
proof. by proc; call poly_basemul_body_ll. qed.

lemma poly_basemul_acc_red_ll : islossless M._poly_basemul_acc_red.
proof. by proc; call poly_basemul_body_ll. qed.

(* the pairs of the code, in the order of the specification *)
lemma bmiE (i : int) : 0 <= i < 256 =>
  nttunpack_idx.[i] = 2 * MLKEM_basemul_avx2.bmi (i %/ 32) (i %% 16) + i %% 32 %/ 16.
proof.
move=> rgi; rewrite Array256.get_of_list 1://; move: i rgi.
by apply/MLKEM_ntt_levels.allP_range; rewrite -iotaredE /MLKEM_basemul_avx2.bmi.
qed.

lemma nttunpack_get (p : 'a Array256.t) (i : int) :
  0 <= i < 256 => (nttunpack p).[i] = p.[nttunpack_idx.[i]].
proof. by move=> rgi; rewrite nttunpackE initiE. qed.

lemma bmi_split (i : int) : 0 <= i < 256 => exists k l t,
  0 <= k < 8 /\ 0 <= l < 16 /\ 0 <= t < 2 /\ i = 32 * k + l + 16 * t
  /\ nttunpack_idx.[i] = 2 * MLKEM_basemul_avx2.bmi k l + t.
proof.
move=> rgi; exists (i %/ 32) (i %% 16) (i %% 32 %/ 16).
by rewrite bmiE //; smt().
qed.

lemma bmi_idx_rg (k l t : int) : 0 <= k < 8 => 0 <= l < 16 => 0 <= t < 2 =>
  0 <= 2 * MLKEM_basemul_avx2.bmi k l + t < 256.
proof.
move=> rgk rgl rgt; rewrite /MLKEM_basemul_avx2.bmi.
have hq : 0 <= k %/ 4 < 2 by rewrite divz_ge0 // ltz_divLR // /#.
have hr : 0 <= k %% 4 < 4 by rewrite modz_ge0 // ltz_pmod.
by smt().
qed.

(* the product of two polynomials of magnitude at most 2 q, coefficient
   by coefficient *)
lemma bmres_lift (a b : W16.t Array256.t) (_a _b : poly) :
  lift_array256 a = nttunpack _a => signed_bound_cxq a 0 256 2 =>
  lift_array256 b = nttunpack _b => signed_bound_cxq b 0 256 2 =>
  forall i, 0 <= i < 256 =>
       incoeff (W16.to_sint (MLKEM_basemul_avx2.bmres a b).[i])
         = (nttunpack (scale (basemul _a _b) (incoeff 169))).[i]
    /\ `|W16.to_sint (MLKEM_basemul_avx2.bmres a b).[i]| < 2 * 3329.
proof.
move=> hla hba hlb hbb.
have hv := MLKEM_basemul_avx2.bmres_val a b _a _b _ _.
- move=> i rgi; have := hba i rgi; have := hbb i rgi; rewrite !b16E qE /#.
- move=> k l t rgk rgl rgt; have rgi : 0 <= 32 * k + l + 16 * t < 256 by smt().
  pose j := 32 * k + l + 16 * t.
  have := bmiE _ rgi; have -> : j %/ 32 = k by smt().
  have -> : j %% 16 = l by smt().
  have -> : j %% 32 %/ 16 = t by smt().
  by move=> <-; rewrite -!nttunpack_get // -hla -hlb /lift_array256 !mapiE.
move=> i rgi; have [k l t [rgk [rgl [rgt [-> eu]]]]] := bmi_split _ rgi.
rewrite nttunpack_get 1:/# eu /scale mapiE 1:bmi_idx_rg //=.
by have [-> hr] := hv k l t _ _ _.
qed.

hoare poly_basemul_avx2_h _a _b :
  M._poly_basemul :
    lift_array256 ap = nttunpack _a /\ signed_bound_cxq ap 0 256 2
    /\ lift_array256 bp = nttunpack _b /\ signed_bound_cxq bp 0 256 2
   ==>
    lift_array256 res = nttunpack (scale (basemul _a _b) (incoeff 169))
    /\ signed_bound_cxq res 0 256 2.
proof.
exlim ap, bp => a0 b0; conseq (MLKEM_basemul_avx2.poly_basemul_h a0 b0) => //.
move=> &m [#] -> -> hla hba hlb hbb r ->.
have hv := bmres_lift ap{m} bp{m} _a _b hla hba hlb hbb.
split.
- by apply Array256.ext_eq => i rgi; rewrite /lift_array256 mapiE //=; have [-> _] := hv i rgi.
by move=> i rgi; rewrite b16E qE; have [_ hr] := hv i rgi; smt().
qed.

(* the accumulation on a destination of magnitude at most c q *)
hoare poly_basemul_acc_avx2_h (c : int) _r _a _b :
  M._poly_basemul_acc :
    0 <= c <= 6 /\ lift_array256 rp = _r /\ signed_bound_cxq rp 0 256 c
    /\ lift_array256 ap = nttunpack _a /\ signed_bound_cxq ap 0 256 2
    /\ lift_array256 bp = nttunpack _b /\ signed_bound_cxq bp 0 256 2
   ==>
    lift_array256 res = _r &+ nttunpack (scale (basemul _a _b) (incoeff 169))
    /\ signed_bound_cxq res 0 256 (c + 2).
proof.
exlim rp, ap, bp => r0 a0 b0.
conseq (MLKEM_basemul_avx2.poly_basemul_acc_h r0 a0 b0) => //.
move=> &m [#] -> -> -> ge0c le6c hlr hbr hla hba hlb hbb r ->.
have hv := bmres_lift ap{m} bp{m} _a _b hla hba hlb hbb.
have hf : forall i, 0 <= i < 256 =>
       incoeff (W16.to_sint (MLKEM_basemul_avx2.bmacc 1 rp{m} ap{m} bp{m}).[i])
         = _r.[i] + (nttunpack (scale (basemul _a _b) (incoeff 169))).[i]
    /\ - (c + 2) * 3329 <= W16.to_sint (MLKEM_basemul_avx2.bmacc 1 rp{m} ap{m} bp{m}).[i]
         < (c + 2) * 3329.
- move=> i rgi; have [e hr] := hv i rgi; rewrite /MLKEM_basemul_avx2.bmacc initiE //=.
  have [-> hb] := MLKEM_basemul_avx2.fin1P c _ rp{m}.[i] _ hr _; first smt().
  + by have := hbr i rgi; rewrite b16E qE /#.
  by rewrite e -hlr /lift_array256 mapiE //= ZqRing.addrC.
split.
- apply Array256.ext_eq => i rgi; rewrite /lift_array256 mapiE //= /(&+) map2iE //.
  by have [-> _] := hf i rgi.
by move=> i rgi; rewrite b16E qE; have [_ hb] := hf i rgi; smt().
qed.

hoare poly_basemul_acc_red_avx2_h (c : int) _r _a _b :
  M._poly_basemul_acc_red :
    0 <= c <= 6 /\ lift_array256 rp = _r /\ signed_bound_cxq rp 0 256 c
    /\ lift_array256 ap = nttunpack _a /\ signed_bound_cxq ap 0 256 2
    /\ lift_array256 bp = nttunpack _b /\ signed_bound_cxq bp 0 256 2
   ==>
    lift_array256 res = _r &+ nttunpack (scale (basemul _a _b) (incoeff 169))
    /\ signed_bound_cxq res 0 256 2.
proof.
exlim rp, ap, bp => r0 a0 b0.
conseq (MLKEM_basemul_avx2.poly_basemul_acc_red_h r0 a0 b0) => //.
move=> &m [#] -> -> -> ge0c le6c hlr hbr hla hba hlb hbb r ->.
have hv := bmres_lift ap{m} bp{m} _a _b hla hba hlb hbb.
have hf : forall i, 0 <= i < 256 =>
       incoeff (W16.to_sint (MLKEM_basemul_avx2.bmacc 2 rp{m} ap{m} bp{m}).[i])
         = _r.[i] + (nttunpack (scale (basemul _a _b) (incoeff 169))).[i]
    /\ 0 <= W16.to_sint (MLKEM_basemul_avx2.bmacc 2 rp{m} ap{m} bp{m}).[i] < 2 * 3329.
- move=> i rgi; have [e hr] := hv i rgi; rewrite /MLKEM_basemul_avx2.bmacc initiE //=.
  have [-> hb] := MLKEM_basemul_avx2.fin2P c _ rp{m}.[i] _ hr _; first smt().
  + by have := hbr i rgi; rewrite b16E qE /#.
  by rewrite e -hlr /lift_array256 mapiE //= ZqRing.addrC.
split.
- apply Array256.ext_eq => i rgi; rewrite /lift_array256 mapiE //= /(&+) map2iE //.
  by have [-> _] := hf i rgi.
by move=> i rgi; rewrite b16E qE; have [_ hb] := hf i rgi; smt().
qed.

(* -------------------------------------------------------------------- *)
(* The forward NTT, from the level-by-level proof (MLKEM_ntt_avx2)      *)
lemma poly_ntt_ll : islossless M._poly_ntt.
proof.
proc; inline *; wp; while (true) (2 - i); first by move=> z; auto => /> /#.
by auto => /> /#.
qed.

(* the code returns the leaves, Barrett-reduced, in nttunpack order *)
lemma nttresE (r : W16.t Array256.t) :
  MLKEM_ntt_avx2.nttres r = nttunpack (Array256.map sbred16 (NttKem.reduce_tree r 1)).
proof.
rewrite nttunpackE; apply Array256.ext_eq => j rgj.
rewrite /MLKEM_ntt_avx2.nttres !initiE //= mapiE; first by smt(nttunpack_inbounds).
congr; congr; move: j rgj; apply/MLKEM_ntt_levels.allP_range.
by rewrite -iotaredE /MLKEM_ntt_avx2.fin /MLKEM_ntt_levels.pos2 /MLKEM_ntt_avx2.sigma.
qed.

lemma sbred16P (x : W16.t) :
  incoeff (W16.to_sint (sbred16 x)) = incoeff (W16.to_sint x)
  /\ 0 <= W16.to_sint (sbred16 x) < 2 * q.
proof.
have [h1 h2] := MLKEM_ntt_levels.sbred16P x.
by split; [apply/eq_incoeff; rewrite /coeffcgr qE | rewrite qE].
qed.

lemma poly_ntt_avx2_corr _r :
  phoare [M._poly_ntt :
    rp = _r /\ signed_bound_cxq rp 0 256 2 ==>
    ntt (lift_array256 _r) = lift_array256 (nttpack res) /\
    pos_bound256_cxq res 0 256 2] = 1%r.
proof.
conseq poly_ntt_ll (_ : rp = _r /\ signed_bound_cxq rp 0 256 2 ==>
  ntt (lift_array256 _r) = lift_array256 (nttpack res) /\ pos_bound256_cxq res 0 256 2) => //.
conseq (MLKEM_ntt_avx2.poly_ntt_h _r) => //.
move=> &m [->> hb] r ->; rewrite nttresE nttunpackK.
have hc : NttKem.cbnd _r (2 * q).
- by move=> i rgi; have := hb i rgi; rewrite b16E /q /#.
have hB : 2 * q + 7 * 3329 < 2^15 by rewrite qE.
have [hcb hl] := NttKem.ntt_link _r (2 * q) _ hB hc; first by rewrite qE.
split.
- rewrite -(_ : NttKem.liftw _r = lift_array256 _r) // -hl.
  apply Array256.ext_eq => i rgi.
  rewrite /lift_array256 /NttKem.liftw !mapiE //=.
  by have [-> _] := sbred16P (NttKem.reduce_tree _r 1).[i].
move=> k rgk; rewrite bpos16E nttunpackE initiE //= mapiE; first smt(nttunpack_inbounds).
by have [_] := sbred16P (NttKem.reduce_tree _r 1).[nttunpack_idx.[k]].
qed.

(* -------------------------------------------------------------------- *)
(* The inverse NTT, from the level-by-level proof (MLKEM_invntt_avx2)   *)
lemma poly_invntt_ll : islossless M._poly_invntt.
proof.
proc; inline *; wp; while (true) (2 - i); first by move=> z; auto => /> /#.
by wp; while (true) (2 - i); [move=> z; auto => /> /# | auto => /> /#].
qed.

(* the code reads its input in nttpack order *)
lemma pkE (r : W16.t Array256.t) : MLKEM_invntt_avx2.pk r = nttpack r.
proof.
apply Array256.ext_eq => i rgi; rewrite /MLKEM_invntt_avx2.pk /nttpack !initiE //=.
congr; move: i rgi; apply/MLKEM_ntt_levels.allP_range.
by rewrite /MLKEM_invntt_levels.pkidx -iotaredE.
qed.

lemma poly_invntt_avx2_corr _r :
  phoare [M._poly_invntt :
    lift_array256 (nttpack rp) = lift_array256 _r /\ signed_bound_cxq rp 0 256 4 ==>
    mul1x256 (incoeff W16.modulus) (invntt (lift_array256 _r)) = (lift_array256 res) /\
    signed_bound_cxq res 0 256 1] = 1%r.
proof.
conseq poly_invntt_ll (_ : lift_array256 (nttpack rp) = lift_array256 _r /\
  signed_bound_cxq rp 0 256 4 ==> _) => //.
exlim rp => r0; conseq (MLKEM_invntt_avx2.poly_invntt_h r0); first smt().
move=> &m [->> [hl hb]] _ ->.
(* the expected result, as 16-bit words *)
pose p := Array256.init (fun i => W16.of_int (asint (invntt (lift_array256 _r)).[i])).
have hpE : forall i, 0 <= i < 256 =>
  W16.to_sint p.[i] = asint (invntt (lift_array256 _r)).[i].
- move=> i rgi; rewrite /p initiE //= W16.to_sintK_small //.
  by have := rg_asint (invntt (lift_array256 _r)).[i]; rewrite qE /#.
have hcb : NttKem.cbnd p 3329.
- by move=> i rgi; rewrite hpE //; have := rg_asint (invntt (lift_array256 _r)).[i]; smt(qE).
have hlp : NttKem.liftw p = invntt (lift_array256 _r).
- by apply Array256.ext_eq => i rgi; rewrite NttKem.liftwE // hpE // asintK.
have hv1 : NttKem.icgr p (MLKEM_invntt_avx2.pk arg{m}) 1.
- by apply (NttKem.intt_leaves _ _ 3329) => //; rewrite hlp nttK pkE -hl.
have [hc hbnd] := MLKEM_invntt_avx2.invres_val arg{m} p _ hv1.
- by move=> i rgi; have := hb i rgi; rewrite b16E qE /#.
split.
- apply Array256.ext_eq => i rgi; rewrite -hlp /lift_array256 !mapiE //=.
  by rewrite -incoeffM; apply/eq_incoeff; rewrite /coeffcgr qE hc.
by move=> k rgk; rewrite b16E qE; have := hbnd k _ => // /#.
qed.

(* variant-independent register shuffles (relocated from the per-variant NTT_avx2) *)
abbrev shuffle8_idx = Array32.of_list witness
  [0; 1; 2; 3; 4; 5; 6; 7; 16; 17; 18; 19; 20; 21; 22; 23;
   8; 9; 10; 11; 12; 13; 14; 15; 24; 25; 26; 27; 28; 29; 30; 31].

abbrev shuffle4_idx = Array32.of_list witness
  [0; 1; 2; 3; 16; 17; 18; 19; 8; 9; 10; 11; 24; 25; 26; 27;
   4; 5; 6; 7; 20; 21; 22; 23; 12; 13; 14; 15; 28; 29; 30; 31].

abbrev shuffle2_idx = Array32.of_list witness
  [0; 1; 16; 17; 4; 5; 20; 21; 8; 9; 24; 25; 12; 13; 28; 29;
   2; 3; 18; 19; 6; 7; 22; 23; 10; 11; 26; 27; 14; 15; 30; 31].

abbrev shuffle1_idx = Array32.of_list witness
  [0; 16; 2; 18; 4; 20; 6; 22; 8; 24; 10; 26; 12; 28; 14; 30;
   1; 17; 3; 19; 5; 21; 7; 23; 9; 25; 11; 27; 13; 29; 15; 31].

op shuf8 (a b: 'a Array16.t) : ('a Array16.t * 'a Array16.t) =
  let c = Array32.init (fun i => if 16 <= i then b.[i %% 16] else a.[i]) in
  let cr = Array32.init (fun i => c.[shuffle8_idx.[i]]) in
  let ar = Array16.init (fun i => cr.[i]) in
  let br = Array16.init (fun i => cr.[i + 16]) in
  (ar, br).

op shuf4 (a b: 'a Array16.t) : ('a Array16.t * 'a Array16.t) =
  let c = Array32.init (fun i => if 16 <= i then b.[i %% 16] else a.[i]) in
  let cr = Array32.init (fun i => c.[shuffle4_idx.[i]]) in
  let ar = Array16.init (fun i => cr.[i]) in
  let br = Array16.init (fun i => cr.[i + 16]) in
  (ar, br).

op shuf2 (a b: 'a Array16.t) : ('a Array16.t * 'a Array16.t) =
  let c = Array32.init (fun i => if 16 <= i then b.[i %% 16] else a.[i]) in
  let cr = Array32.init (fun i => c.[shuffle2_idx.[i]]) in
  let ar = Array16.init (fun i => cr.[i]) in
  let br = Array16.init (fun i => cr.[i + 16]) in
  (ar, br).

op shuf1 (a b: 'a Array16.t) : ('a Array16.t * 'a Array16.t) =
  let c = Array32.init (fun i => if 16 <= i then b.[i %% 16] else a.[i]) in
  let cr = Array32.init (fun i => c.[shuffle1_idx.[i]]) in
  let ar = Array16.init (fun i => cr.[i]) in
  let br = Array16.init (fun i => cr.[i + 16]) in
  (ar, br).

end NTT_avx2_polyT.
