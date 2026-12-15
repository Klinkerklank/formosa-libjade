(* HashT.ec: the functional correctness of the hash functions PRF_msg,
   H_msg, PRF, F, H and T_l (FIPS 205 sections 10 and 11).

   For SHA2, PK.seed enters the hash functions as a precomputed state:
   the 96-byte cache holds the SHA-256 state after the block PK.seed ||
   toByte(0, 64 - n), then (n = 24, 32) the SHA-512 state after PK.seed ||
   toByte(0, 128 - n). cache_ok PK.seed cache states that it does.

   Every specification function f gets three lemmas about the Jasmin
   procedure that implements it:
     f_terminates : the procedure is lossless (it always terminates);
     f_correct    : a hoare judgment: if it terminates, the result is f's;
     f_complete   : a phoare judgment = 1: it terminates with f's result.
   f_complete follows from the other two (conseq f_terminates f_correct).

   The specification is FIPS 205 as FIPS205_Hash.ec.
   The implementation is src/slhdsa/avx2/sct/common/hash/hash_shake256.jinc (SHAKE), hash_sha256.jinc
   (SHA2, n = 16) and hash_sha512.jinc (SHA2, n = 24 and 32).
   Each family of parameter sets has its own generic model (Base<F>T), so
   the lemmas are stated once per family: <Layer>ShakeT, <Layer>Sha2sT and
   <Layer>Sha2lT. The Sha2s and Sha2l code is the same Jasmin source; their
   models differ only where SHA-512 replaces SHA-256 (H, T_l, H_msg and
   PRF_msg for n = 24 and 32). *)

require import AllCore List IntDiv.
from Jasmin require import JModel_x86.
require import Array1 Array2 Array3 Array4 Array5 Array6 Array7 Array8 Array12
 Array16 Array22 Array24 Array25 Array32 Array35 Array36 Array38 Array40
 Array48 Array54 Array64 Array68 Array80 Array88 Array96 Array128 Array176
 Array192 Array256 Array560 Array576 Array582 Array640 Array4480 WArray16
 WArray22 WArray32 WArray38 WArray48 WArray54 WArray64 WArray80 WArray88
 WArray96 WArray128 WArray176 WArray192 WArray200 WArray256 WArray512
 WArray560 WArray576 WArray582 WArray640 WArray800 WArray1280 WArray2048
 WArray2560 WArray4480.
require import Bytes FIPS205_Params FIPS205_Encoding FIPS205_Address FIPS205_Hash.
require import FIPS205_External.
require import SlhdsaRepr SlhdsaSupport.
require BaseShakeT BaseSha2sT BaseSha2lT AdrsT.
from Keccak require import Keccakf1600 Keccak1600_ref Keccak1600_fixedsizes_avx2.
from Keccak require Keccakf1600_avx2x4.

(* The parallel variants (thash_x4 and t_len_x4 for SHAKE; __F_x8,
   __T_len_x8, __H_lanes and the other x8 procedures for SHA2) compute
   several of these hashes at once. They are not specification functions:
   their lemmas (every lane is F, H or T_l) are supporting lemmas of
   WotsT, XmssT and ForsT. *)

(* ==================================================================== *)
(* Hash, for the SHAKE parameter sets (SLH-DSA-SHAKE-128s/f, -192s/f,
   -256s/f). *)
abstract theory HashShakeT.

clone import BaseShakeT.BaseShakeT as B.
import R.
import Array_fors_kpad_bytes WArray_fors_kpad_bytes Array_fors_roots
 WArray_fors_roots Array_fors_sig WArray_fors_sig Array_fors_tree_bytes
 Array_ht_sig Array_idx_leaf_len Array_idx_tree_len Array_lanes2_bytes
 WArray_lanes2_bytes Array_md_len Array_seeds_bytes Array_sk_bytes
 WArray_sk_bytes Array_spx_k Array_spx_len Array_spx_len1 Array_spx_m
 Array_spx_n WArray_spx_n Array_spx_sig Array_wots_lanes
 Array_wots_lanes_bytes WArray_wots_lanes_bytes Array_wots_sig WArray_wots_sig
 Array_wots_sig4 WArray_wots_sig4 Array_xmss_sig Array_xmss_tree_bytes.

(* The ADRS procedures of this same model M (AdrsT). *)
clone AdrsT.AdrsShakeT as Adrs with theory B <- B.

(* the SHAKE procedures init, absorb, and squeeze, for the different sizes *)
clone KeccakArrayAvx2 as A32   with op _ASIZE <- 32,         theory A <- Array32,          theory WA <- WArray32.
clone KeccakArrayAvx2 as AN    with op _ASIZE <- spx_n,      theory A <- Array_spx_n,      theory WA <- WArray_spx_n.
clone KeccakArrayAvx2 as ALENN with op _ASIZE <- wots_sig,   theory A <- Array_wots_sig,   theory WA <- WArray_wots_sig.
clone KeccakArrayAvx2 as AKN   with op _ASIZE <- fors_roots, theory A <- Array_fors_roots, theory WA <- WArray_fors_roots.

(* M's initialisation is fips202's __state_init. *)
equiv state_init_eq :
  M.__state_init ~ Keccak1600_Jazz.M.__state_init : ={arg} ==> ={res}.
proof.
  proc.   (* replace both procedures by their bodies *)
  by sim. (* the two bodies are the same code *)
qed.

(* M's initialisation always terminates. *)
lemma state_init_ll : islossless M.__state_init.
proof.
  conseq state_init_eq Keccak1600_ref.state_init_ll => //. (* lossless as fips202's __state_init, through the equivalence *)
  move=> &1 _ /=.                                          (* introduce M's memory &1, drop the true precondition *)
  by exists arg{1}.                                        (* run fips202's __state_init on M's argument arg{1} *)
qed.

(* M's initialisation is fips202's __state_init_avx2. *)
equiv init_eq :
  M.__state_init_avx2 ~ Keccak1600_Jazz.M.__state_init_avx2 : ={arg} ==> ={res}.
proof.
  proc.   (* replace both procedures by their bodies *)
  by sim. (* the two bodies are the same code *)
qed.

(*  M's AVX2 initialisation always terminates. *)
lemma init_ll : islossless M.__state_init_avx2.
proof.
  by conseq init_eq Keccak1600_avx2.state_init_avx2_ll => //. (* lossless as fips202's __state_init_avx2, through the equivalence *)
qed.

(* M's absorb of 32 bytes is fips202's __absorb_avx2 at size 32. *)
equiv absorb_32_eq :
  M.a_32____absorb_avx2 ~ A32.MM.__absorb_avx2 : ={arg} ==> ={res}.
proof.
  proc.   (* replace both procedures by their bodies *)
  by sim. (* the two bodies are the same code *)
qed.

(* M's absorb of 32 bytes always terminates. *)
lemma absorb_32_ll : islossless M.a_32____absorb_avx2.
proof.
  conseq absorb_32_eq A32.absorb_avx2_ll => //. (* lossless as fips202's __absorb_avx2, through the equivalence *)
  move=> &1 _ /=.                               (* introduce M's memory &1, drop the true precondition *)
  by exists arg{1}.                             (* run fips202's __absorb_avx2 on M's argument arg{1} *)
qed.

(* M's absorb of n bytes is fips202's __absorb_avx2 at size n. *)
equiv absorb_N_eq :
  M.a_N____absorb_avx2 ~ AN.MM.__absorb_avx2 : ={arg} ==> ={res}.
proof.
  proc.   (* replace both procedures by their bodies *)
  by sim. (* the two bodies are the same code *)
qed.

(* M's absorb of n bytes always terminates. *)
lemma absorb_N_ll : islossless M.a_N____absorb_avx2.
proof.
  conseq absorb_N_eq AN.absorb_avx2_ll => //. (* lossless as fips202's __absorb_avx2, through the equivalence *)
  move=> &1 _ /=.                             (* introduce M's memory &1, drop the true precondition *)
  by exists arg{1}.                           (* run fips202's __absorb_avx2 on M's argument arg{1} *)
qed.

(* M's absorb of len*n bytes is fips202's __absorb_avx2 at size len*n. *)
equiv absorb_LENN_eq :
  M.a_LENN____absorb_avx2 ~ ALENN.MM.__absorb_avx2 : ={arg} ==> ={res}.
proof.
  proc.   (* replace both procedures by their bodies *)
  by sim. (* the two bodies are the same code *)
qed.

(* M's absorb of len*n bytes always terminates. *)
lemma absorb_LENN_ll : islossless M.a_LENN____absorb_avx2.
proof.
  conseq absorb_LENN_eq ALENN.absorb_avx2_ll => //. (* lossless as fips202's __absorb_avx2, through the equivalence *)
  move=> &1 _ /=.                                   (* introduce M's memory &1, drop the true precondition *)
  by exists arg{1}.                                 (* run fips202's __absorb_avx2 on M's argument arg{1} *)
qed.

(* M's absorb of k*n bytes is fips202's __absorb_avx2 at size k*n. *)
equiv absorb_KN_eq :
  M.a_KN____absorb_avx2 ~ AKN.MM.__absorb_avx2 : ={arg} ==> ={res}.
proof.
  proc.   (* replace both procedures by their bodies *)
  by sim. (* the two bodies are the same code *)
qed.

(* M's absorb of len*n bytes always terminates. *)
lemma absorb_KN_ll : islossless M.a_KN____absorb_avx2.
proof.
  conseq absorb_KN_eq AKN.absorb_avx2_ll => //. (* lossless as fips202's __absorb_avx2, through the equivalence *)
  move=> &1 _ /=.                               (* introduce M's memory &1, drop the true precondition *)
  by exists arg{1}.                             (* run fips202's __absorb_avx2 on M's argument arg{1} *)
qed.

(* M's squeeze of n bytes is fips202's __squeeze_avx2 at size n. *)
equiv squeeze_N_eq :
  M.a_N____squeeze_avx2 ~ AN.MM.__squeeze_avx2 : ={arg} ==> ={res}.
proof.
  proc.   (* replace both procedures by their bodies *)
  by sim. (* the two bodies are the same code *)
qed.

(* M's squeeze of n bytes always terminates. *)
lemma squeeze_N_ll : islossless M.a_N____squeeze_avx2.
proof.
  conseq squeeze_N_eq AN.squeeze_avx2_ll => //. (* lossless as fips202's __squeeze_avx2, through the equivalence *)
  move=> &1 _ /=.                               (* introduce M's memory &1, drop the true precondition *)
  by exists arg{1}.                             (* run fips202's __squeeze_avx2 on M's argument arg{1} *)
qed.

(* M's Keccak-f[1600] permutation is fips202's _keccakf1600. *)
equiv keccakf1600_eq :
  M._keccakf1600 ~ Keccak1600_Jazz.M._keccakf1600 : ={arg} ==> ={res}.
proof.
  proc.   (* replace both procedures by their bodies *)
  by sim. (* the two bodies are the same code *)
qed.

(* M's Keccak-f[1600] permutation always terminates. *)
lemma keccakf1600_ll : islossless M._keccakf1600.
proof.
  conseq keccakf1600_eq Top.Keccakf1600.keccakf1600_ll => //. (* lossless as fips202's _keccakf1600, through the equivalence *)
  move=> &1 _ /=.                                             (* introduce M's memory &1, drop the true precondition *)
  by exists arg{1}.                                           (* run fips202's _keccakf1600 on M's argument arg{1} *)
qed.

(* M's "permute if the block is full" step always terminates. *)
lemma consider_permute_ll : islossless M.__shake256_consider_permute.
proof.
  proc. (* replace M.__shake256_consider_permute by its body *)
  if.   (* check whether the block is full *)

  (* the block is full, permute *)
  - wp. call keccakf1600_ll. by auto. (* permuting the state always terminates *)

  (* the block is not full, nothing happens *)
  - by auto. (* the else branch is empty *)
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: PRF_msg(SK.prf, opt_rand, M') with M' = toByte(0, 1)
   || toByte(|ctx|, 1) || ctx || M read from memory: the randomizer R of
   Algorithm 19 line 3. SHAKE256 for SHAKE, HMAC-SHA-256 (n = 16) or HMAC-
   SHA-512 (n = 24, 32) for SHA2. *)

(* (SHAKE) Termination: M.pRF_msg always terminates. *)
lemma pRF_msg_terminates : islossless M.pRF_msg.
proof.
  proc. (* replace M.pRF_msg by its body *)

  seq 14 : true => //. (* split off the trailing output copy loops *)

  (* code before the output copy loops *)
  - call keccakf1600_ll.          (* SHAKE: permuting the state always terminates *)
    wp. call consider_permute_ll. (* SHAKE: permuting the state always terminates *)
    wp. call consider_permute_ll. (* SHAKE: permuting the state always terminates *)

    while (true) (to_uint msg_len - to_uint msg_offset). (* loop over the message string *)

    (* while: code in the message string loop *)
    - auto.

      if. (* check whether the state needs to be permuted *)

      (* if: the state buffer is full, so a permutation is needed *)
      - wp. call keccakf1600_ll. auto.                 (* SHAKE: permuting the state always terminates *)
        move=> &hr [[h <-] _]. exact (ult_incr _ _ h). (* the offset grows by one, so the variant shrinks *)

      (* if: the state buffer is not full *)
      - auto.                                          (* only simple assignments remain *)
        move=> &hr [[h <-] _]. exact (ult_incr _ _ h). (* the offset grows by one, so the variant shrinks *)

    (* while: code before the message string loop *)
    - wp.

      while (true) (to_uint ctx_len - to_uint ctx_offset). (* loop over the context string *)

      (* while: code in the context string loop *)
      - auto.

        if. (* check whether the state needs to be permuted *)

        (* if: the state buffer is full, so a permutation is needed *)
        - wp. call keccakf1600_ll. auto.                 (* SHAKE: permuting the state always terminates *)
          move=> &hr [[h <-] _]. exact (ult_incr _ _ h). (* the offset grows by one, so the variant shrinks *)

        (* if: the state buffer is not full *)
        - auto.                                          (* only simple assignments remain *)
          move=> &hr [[h <-] _]. exact (ult_incr _ _ h). (* the offset grows by one, so the variant shrinks *)

      (* while: code before the context string loop *)
      - conseq (: true ==> true). (* forget the exit conditions of the context and message loops ... *)

        (* ... which hold once their variants are <= 0 *)
        - move=> &hr _ /= c. split=> [|_ m].
          - exact ult_stop. (* the context string loop stops *)
          - exact ult_stop. (* the message string loop stops *)

        wp. seq 2 : true => //. (* split off the fixed-size input absorption *)

        (* SHAKE state initialisation *)
        - call state_init_ll. by auto. (* SHAKE: state initialisation always terminates *)

        (* parameter-dependent code of the input copy loops *)
        - if. (* check whether spx_n = 16 *)

          (* if: spx_n = 16 *)
          - by auto. (* only simple statements remain *)

          (* if: spx_n <> 16 *)
          - if. (* check whether spx_n = 24 *)

            (* if: spx_n = 24 *)
            - wp.

              while (true) (24 - i). (* copy optrand one byte at a time *)

              (* while: code in the optrand copy loop *)
              - auto. move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

              (* while: code before the optrand copy loop *)
              - wp.

                while (true) (24 - i). (* copy SK.prf one byte at a time *)

                (* while: code in the SK.prf copy loop *)
                - auto. move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

                (* while: code before the SK.prf copy loop *)
                - auto. move=> _ _ i0.
                  split=> [|_ i1].
                  - exact lt_stop. (* the SK.prf copy loop stops *)
                  exact lt_stop.   (* the optrand copy loop stops *)

            (* if: spx_n = 32 *)
            - by auto. (* only simple statements remain *)

  (* parameter-dependent code of the output copy loops *)
  - if. (* check whether spx_n = 16 *)

    (* if: spx_n = 16 *)
    - by auto. (* only simple statements remain *)

    (* if: spx_n <> 16 *)
    - if. (* check whether spx_n = 24 *)

      (* if: spx_n = 24 *)
      - while (true) (24 - i). (* copy the output one byte at a time *)

        (* while: code in the output copy loop *)
        - auto. move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

        (* while: code before the output copy loop *)
        - auto. move=> _ _ i0. exact lt_stop. (* the loop stops once its variant is <= 0 *)

      (* if: spx_n = 32 *)
      - by auto. (* only simple statements remain *)
qed.

(* (SHAKE) Termination: __PRF_msg always terminates. *)
lemma PRF_msg_terminates : islossless M.__PRF_msg.
proof.
  proc.
  wp.
  call pRF_msg_terminates.
  by auto.
qed.

(* (SHAKE) Correctness: if __PRF_msg terminates, its result is the one of the
   specification (partial correctness). *)
lemma PRF_msg_correct (_sk_prf _opt_rand _msg : bytes) :
  hoare [ M.__PRF_msg :
       to_list skprf = _sk_prf
    /\ to_list optrand = _opt_rand
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = PRF_msg R.p _sk_prf _opt_rand _msg ].
proof. admit. qed.

(* (SHAKE) Completeness: __PRF_msg always terminates, with the result of the
   specification (total correctness: PRF_msg_terminates and PRF_msg_correct
   together). *)
lemma PRF_msg_complete (_sk_prf _opt_rand _msg : bytes) :
  phoare [ M.__PRF_msg :
       to_list skprf = _sk_prf
    /\ to_list optrand = _opt_rand
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = PRF_msg R.p _sk_prf _opt_rand _msg ] = 1%r.
proof.
  by conseq PRF_msg_terminates (PRF_msg_correct _sk_prf _opt_rand _msg).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: H_msg(R, PK.seed, PK.root, M'), the m-byte digest of
   Algorithms 19 and 20 (line 5 resp. 8): SHAKE256 for SHAKE, MGF1-SHA-256
   (n = 16) or MGF1-SHA-512 (n = 24, 32) of a SHA-2 digest for SHA2.

   formosa-xmss: Correctness_Hash.hash_message_correct (__hash_message ~
   M_Hash.hash): the reading of the message from memory carries over; the
   hash differs (and SHA-256 itself is axiomatised there). *)

(* (SHAKE) Termination: M.h_msg always terminates. *)
lemma h_msg_terminates : islossless M.h_msg.
proof.
  proc. (* replace M.h_msg by its body *)

  seq 14 : true => //. (* split off the trailing output copy loop *)

  (* code before the output copy loop *)
  - call keccakf1600_ll.          (* SHAKE: permuting the state always terminates *)
    wp. call consider_permute_ll. (* SHAKE: permuting the state always terminates *)
    wp. call consider_permute_ll. (* SHAKE: permuting the state always terminates *)

    while (true) (to_uint msg_len - to_uint msg_offset). (* loop over the message string *)

    (* while: code in the message string loop *)
    - auto.

      if. (* check whether the state needs to be permuted *)

      (* if: the state buffer is full, so a permutation is needed *)
      - wp. call keccakf1600_ll. auto.                 (* SHAKE: permuting the state always terminates *)
        move=> &hr [[h <-] _]. exact (ult_incr _ _ h). (* the offset grows by one, so the variant shrinks *)

      (* if: the state buffer is not full *)
      - auto.                                          (* only simple assignments remain *)
        move=> &hr [[h <-] _]. exact (ult_incr _ _ h). (* the offset grows by one, so the variant shrinks *)

    (* while: code before the message string loop *)
    - wp.

      while (true) (to_uint ctx_len - to_uint ctx_offset). (* loop over the context string *)

      (* while: code in the context string loop *)
      - auto.

        if. (* check whether the state needs to be permuted *)

        (* if: the state buffer is full, so a permutation is needed *)
        - wp. call keccakf1600_ll. auto.                 (* SHAKE: permuting the state always terminates *)
          move=> &hr [[h <-] _]. exact (ult_incr _ _ h). (* the offset grows by one, so the variant shrinks *)

        (* if: the state buffer is not full *)
        - auto.                                          (* only simple assignments remain *)
          move=> &hr [[h <-] _]. exact (ult_incr _ _ h). (* the offset grows by one, so the variant shrinks *)

      (* while: code before the context string loop *)
      - conseq (: true ==> true). (* forget the exit conditions of the context and message loops ... *)

        (* ... which hold once their variants are <= 0 *)
        - move=> &hr _ /= c. split=> [|_ m].
          - exact ult_stop. (* the context string loop stops *)
          - exact ult_stop. (* the message string loop stops *)

        wp. seq 2 : true => //. (* split off the fixed-size input absorption *)

        (* SHAKE state initialisation *)
        - call state_init_ll. by auto. (* SHAKE: state initialisation always terminates *)

        (* parameter-dependent code of the input copy loops *)
        - if. (* check whether spx_n = 16 *)

          (* if: spx_n = 16 *)
          - by auto. (* only simple statements remain *)

          (* if: spx_n <> 16 *)
          - if. (* check whether spx_n = 24 *)

            (* if: spx_n = 24 *)
            - wp.

              while (true) (24 - i). (* copy PK.root one byte at a time *)

              (* while: code in the PK.root copy loop *)
              - auto. move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

              (* while: code before the PK.root copy loop *)
              - wp.

                while (true) (24 - i). (* copy PK.seed one byte at a time *)

                (* while: code in the PK.seed copy loop *)
                - auto. move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

                (* while: code before the PK.seed copy loop *)
                - wp.

                  while (true) (24 - i). (* copy R one byte at a time *)

                  (* while: code in the R copy loop *)
                  - auto. move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

                  (* while: code before the R copy loop *)
                  - auto. move=> _ _ i0.
                    split=> [|_ i1].
                    - exact lt_stop. (* the R copy loop stops *)
                    split=> [|_ i2].
                    - exact lt_stop. (* the PK.seed copy loop stops *)
                    exact lt_stop.   (* the PK.root copy loop stops *)

            (* if: spx_n = 32 *)
            - by auto. (* only simple statements remain *)

  (* copy the m-byte digest out of the state *)
  - while (true) (spx_m - i). (* copy the digest one byte at a time *)

    (* while: code in the digest copy loop *)
    - auto. move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

    (* while: code before the digest copy loop *)
    - auto. move=> _ _ i0. exact lt_stop. (* the loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __H_msg always terminates. *)
lemma H_msg_terminates : islossless M.__H_msg.
proof.
  proc.
  wp.
  call h_msg_terminates.
  by auto.
qed.

(* (SHAKE) Correctness: if __H_msg terminates, its result is the one of the
   specification (partial correctness). *)
lemma H_msg_correct (_r _pk_seed _pk_root _msg : bytes) :
  hoare [ M.__H_msg :
       to_list r = _r
    /\ to_list pkseed = _pk_seed
    /\ to_list pkroot = _pk_root
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = H_msg R.p _r _pk_seed _pk_root _msg ].
proof. admit. qed.

(* (SHAKE) Completeness: __H_msg always terminates, with the result of the
   specification (total correctness: H_msg_terminates and H_msg_correct
   together). *)
lemma H_msg_complete (_r _pk_seed _pk_root _msg : bytes) :
  phoare [ M.__H_msg :
       to_list r = _r
    /\ to_list pkseed = _pk_seed
    /\ to_list pkroot = _pk_root
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = H_msg R.p _r _pk_seed _pk_root _msg ] = 1%r.
proof.
  by conseq H_msg_terminates (H_msg_correct _r _pk_seed _pk_root _msg).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: PRF(PK.seed, SK.seed, ADRS): the n-byte secret values
   of WOTS+ (Algorithms 6 and 7) and FORS (Algorithm 14).

   formosa-xmss: Correctness_Hash.prf_keygen_correctness (__prf_keygen ~
   Hash.prf_keygen, PRF(SK.seed, PK.seed || ADRS) of the RFC 8391 errata):
   the closest one. *)

(* (SHAKE) Termination: M.pRF always terminates. *)
lemma pRF_terminates : islossless M.pRF.
proof.
  proc.                               (* replace M.pRF by its body *)
  call squeeze_N_ll.                  (* SHAKE: squeezing always terminates *)
  call absorb_N_ll.                   (* SHAKE: absorbing N bytes always terminates *)
  call absorb_32_ll.                  (* SHAKE: absorbing 32 bytes always terminates *)
  call Adrs.adrs_to_bytes_terminates. (* ADRS: converting to bytes always terminates *)
  call absorb_N_ll.                   (* SHAKE: absorbing N bytes always terminates *)
  call init_ll.                       (* SHAKE: initialisation always terminates *)
  by auto.                            (* only simple assignments remain *)
qed.

(* (SHAKE) Termination: __PRF always terminates. *)
lemma PRF_terminates : islossless M.__PRF.
proof.
  proc.                (* replace M.__PRF by its body *)
  wp.                  (* remove the trailing simple assignment *)
  call pRF_terminates. (* M.pRF always terminates *)
  by auto.             (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __PRF terminates, its result is the one of the
   specification (partial correctness). *)
lemma PRF_correct (_pk_seed _sk_seed : bytes) (_a : adrs) :
  hoare [ M.__PRF :
       to_list pkseed = _pk_seed
    /\ to_list skseed = _sk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res = PRF R.p _pk_seed _sk_seed _a ].
proof. admit. qed.

(* (SHAKE) Completeness: __PRF always terminates, with the result of the
   specification (total correctness: PRF_terminates and PRF_correct
   together). *)
lemma PRF_complete (_pk_seed _sk_seed : bytes) (_a : adrs) :
  phoare [ M.__PRF :
       to_list pkseed = _pk_seed
    /\ to_list skseed = _sk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res = PRF R.p _pk_seed _sk_seed _a ] = 1%r.
proof.
  by conseq PRF_terminates (PRF_correct _pk_seed _sk_seed _a).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: F(PK.seed, ADRS, M_1), the n-byte chaining function of
   WOTS+ (Algorithm 5) and the FORS leaves (Algorithms 15 and 17). The input
   M_1 is the initial content of out (the function hashes in place).

   formosa-xmss: GenChainProof.thash_f_equiv (__thash_f ~ ThashF.thash_f):
   same shape, but RFC 8391 F derives a key and a bitmask with the PRF
   first; SLH-DSA has neither, so the proof gets simpler. *)

(* (SHAKE) Termination: M.f always terminates. *)
lemma f_terminates : islossless M.f.
proof.
  proc.                               (* replace M.f by its body *)
  call squeeze_N_ll.                  (* SHAKE: squeezing always terminates *)
  call absorb_N_ll.                   (* SHAKE: absorbing N bytes always terminates *)
  call absorb_32_ll.                  (* SHAKE: absorbing 32 bytes always terminates *)
  call Adrs.adrs_to_bytes_terminates. (* ADRS: converting to bytes always terminates *)
  call absorb_N_ll.                   (* SHAKE: absorbing N bytes always terminates *)
  call init_ll.                       (* SHAKE: initialisation always terminates *)
  by auto.                            (* only simple assignments remain *)
qed.

(* (SHAKE) Termination: __F always terminates. *)
lemma F_terminates : islossless M.__F.
proof.
  proc.              (* replace M.__F by its body *)
  wp.                (* remove the trailing simple assignment *)
  call f_terminates. (* M.f always terminates *)
  by auto.           (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __F terminates, its result is the one of the
   specification (partial correctness). *)
lemma F_correct (_pk_seed : bytes) (_a : adrs) (_m1 : bytes) :
  hoare [ M.__F :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list out = _m1
    ==>
       to_list res = F R.p _pk_seed _a _m1 ].
proof. admit. qed.

(* (SHAKE) Completeness: __F always terminates, with the result of the
   specification (total correctness: F_terminates and F_correct together). *)
lemma F_complete (_pk_seed : bytes) (_a : adrs) (_m1 : bytes) :
  phoare [ M.__F :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list out = _m1
    ==>
       to_list res = F R.p _pk_seed _a _m1 ] = 1%r.
proof.
  by conseq F_terminates (F_correct _pk_seed _a _m1).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: H(PK.seed, ADRS, M_2), the 2n-to-n tree hash of XMSS
   (Algorithms 9 and 11) and FORS (Algorithms 15 and 17): M_2 = in1 || in2.

   formosa-xmss: Correctness_Hash.rand_hash_results (__thash_h ~
   Hash.rand_hash): same inputs, minus the two bitmasks and the key of RFC
   8391. *)

(* (SHAKE) Termination: M.h always terminates. *)
lemma h_terminates : islossless M.h.
proof.
  proc.                               (* replace M.h by its body *)
  call squeeze_N_ll.                  (* SHAKE: squeezing always terminates *)
  call absorb_N_ll.                   (* SHAKE: absorbing N bytes always terminates *)
  call absorb_N_ll.                   (* SHAKE: absorbing N bytes always terminates *)
  call absorb_32_ll.                  (* SHAKE: absorbing 32 bytes always terminates *)
  call Adrs.adrs_to_bytes_terminates. (* ADRS: converting to bytes always terminates *)
  call absorb_N_ll.                   (* SHAKE: absorbing N bytes always terminates *)
  call init_ll.                       (* SHAKE: initialisation always terminates *)
  by auto.                            (* only simple assignments remain *)
qed.

(* (SHAKE) Termination: __H always terminates. *)
lemma H_terminates : islossless M.__H.
proof.
  proc.              (* replace M.__H by its body *)
  wp.                (* remove the trailing simple assignment *)
  call h_terminates. (* M.h always terminates *)
  by auto.           (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __H terminates, its result is the one of the
   specification (partial correctness). *)
lemma H_correct (_pk_seed : bytes) (_a : adrs) (_m1 _m2 : bytes) :
  hoare [ M.__H :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list in1 = _m1
    /\ to_list in2 = _m2
    ==>
       to_list res = H R.p _pk_seed _a (_m1 ++ _m2) ].
proof. admit. qed.

(* (SHAKE) Completeness: __H always terminates, with the result of the
   specification (total correctness: H_terminates and H_correct together). *)
lemma H_complete (_pk_seed : bytes) (_a : adrs) (_m1 _m2 : bytes) :
  phoare [ M.__H :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list in1 = _m1
    /\ to_list in2 = _m2
    ==>
       to_list res = H R.p _pk_seed _a (_m1 ++ _m2) ] = 1%r.
proof.
  by conseq H_terminates (H_correct _pk_seed _a _m1 _m2).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: T_l(PK.seed, ADRS, M_l) for l = len: the compression
   of the len WOTS+ chain ends into the WOTS+ public key (Algorithms 6 and
   8).

   formosa-xmss: none: XMSS compresses the WOTS+ public key with an L-tree
   of H calls (LTReeProof.ltree_correct), SLH-DSA with one call of T_len. *)

(* (SHAKE) Termination: M.t_len always terminates. *)
lemma t_len_terminates : islossless M.t_len.
proof.
  proc.                               (* replace M.t_len by its body *)
  call squeeze_N_ll.                  (* SHAKE: squeezing always terminates *)
  call absorb_LENN_ll.                (* SHAKE: absorbing LEN*N bytes always terminates *)
  call absorb_32_ll.                  (* SHAKE: absorbing 32 bytes always terminates *)
  call Adrs.adrs_to_bytes_terminates. (* ADRS: converting to bytes always terminates *)
  call absorb_N_ll.                   (* SHAKE: absorbing N bytes always terminates *)
  call init_ll.                       (* SHAKE: initialisation always terminates *)
  by auto.                            (* only simple assignments remain *)
qed.

(* (SHAKE) Termination: __T_len always terminates. *)
lemma T_len_terminates : islossless M.__T_len.
proof.
  proc.                  (* replace M.__T_len by its body *)
  wp.                    (* remove the trailing simple assignment *)
  call t_len_terminates. (* M.t_len always terminates *)
  by auto.               (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __T_len terminates, its result is the one of the
   specification (partial correctness). *)
lemma T_len_correct (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  hoare [ M.__T_len :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list chains = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ].
proof. admit. qed.

(* (SHAKE) Completeness: __T_len always terminates, with the result of the
   specification (total correctness: T_len_terminates and T_len_correct
   together). *)
lemma T_len_complete (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  phoare [ M.__T_len :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list chains = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ] = 1%r.
proof.
  by conseq T_len_terminates (T_len_correct _pk_seed _a _ml).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: T_l(PK.seed, ADRS, M_l) for l = k: the compression of
   the k FORS roots into the FORS public key (Algorithm 17, line 24).

   formosa-xmss: none (XMSS has no FORS). *)

(* (SHAKE) Termination: M.t_k always terminates. *)
lemma t_k_terminates : islossless M.t_k.
proof.
  proc.                               (* replace M.t_k by its body *)
  call squeeze_N_ll.                  (* SHAKE: squeezing always terminates *)
  call absorb_KN_ll.                  (* SHAKE: absorbing K*N bytes always terminates *)
  call absorb_32_ll.                  (* SHAKE: absorbing 32 bytes always terminates *)
  call Adrs.adrs_to_bytes_terminates. (* ADRS: converting to bytes always terminates *)
  call absorb_N_ll.                   (* SHAKE: absorbing N bytes always terminates *)
  call init_ll.                       (* SHAKE: initialisation always terminates *)
  by auto.                            (* only simple assignments remain *)
qed.

(* (SHAKE) Termination: __T_k always terminates. *)
lemma T_k_terminates : islossless M.__T_k.
proof.
  proc.                (* replace M.__T_k by its body *)
  wp.                  (* remove the trailing simple assignment *)
  call t_k_terminates. (* M.t_k always terminates *)
  by auto.             (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __T_k terminates, its result is the one of the
   specification (partial correctness). *)
lemma T_k_correct (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  hoare [ M.__T_k :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list roots = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ].
proof. admit. qed.

(* (SHAKE) Completeness: __T_k always terminates, with the result of the
   specification (total correctness: T_k_terminates and T_k_correct
   together). *)
lemma T_k_complete (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  phoare [ M.__T_k :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list roots = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ] = 1%r.
proof.
  by conseq T_k_terminates (T_k_correct _pk_seed _a _ml).
qed.

(* ------------------------------------------------------------------ *)
(* The parallel hashes of FORS: thash_x4 computes F (on n bytes) or H (on
   2n bytes) on four lanes at once, in a 4-way Keccak state. No
   specification function of their own: they are four F's or H's. *)

(* M's 4-way Keccak-f[1600] permutation is fips202's _keccakf1600_avx2x4. *)
equiv keccakf1600_avx2x4_eq :
  M._keccakf1600_avx2x4 ~ Keccak1600_Jazz.M._keccakf1600_avx2x4 : ={arg} ==> ={res}.
proof.
  proc.   (* replace both procedures by their bodies *)
  by sim. (* the two bodies are the same code *)
qed.

(* M's 4-way Keccak-f[1600] permutation always terminates. *)
lemma keccakf1600_avx2x4_ll : islossless M._keccakf1600_avx2x4.
proof.
  conseq keccakf1600_avx2x4_eq Keccakf1600_avx2x4.keccakf1600_avx2x4_ll => //. (* lossless as fips202's _keccakf1600_avx2x4, through the equivalence *)
  move=> &1 _ /=.   (* introduce M's memory &1, drop the true precondition *)
  by exists arg{1}. (* run fips202's _keccakf1600_avx2x4 on M's argument arg{1} *)
qed.

(* (SHAKE) Termination: thash_x4 on n bytes per lane always terminates. *)
lemma thash_x4_n_inner_terminates : islossless M.thash_x4_n____thash_x4.
proof.
  proc. (* replace M.thash_x4_n____thash_x4 by its body *)

  while (true) (4 - l). (* loop over the four output lanes *)

  (* while: code in the lane loop *)
  - move=> z.
    wp.

    while (true) (inc - k). (* loop over the 64-bit words of one lane *)

    (* while: code in the word loop *)
    - move=> z0. auto.
      move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

    (* while: code before the word loop *)
    - auto. move=> &hr [_ <-] /= k0. split.
      - exact lt_stop.         (* the word loop stops once its variant is <= 0 *)
      move=> _. exact lt_incr. (* l grows by one, so the lane variant shrinks *)

  (* while: code before the lane loop *)
  - wp. call keccakf1600_avx2x4_ll. (* SHAKE: the 4-way permutation always terminates *)

    while (true) (25 - k). (* loop over the remaining words of the state, up to word 25 *)

    (* while: code in the padding loop *)
    - move=> z. auto.
      move=> &hr [_ <-]. rewrite if_same. (* both branches of the padding check ... *)
      exact lt_incr.                      (* ... add one to k, so the variant shrinks *)

    (* while: code before the padding loop *)
    - wp.

      while (true) (inc - k). (* loop over the 64-bit words of the four n-byte inputs *)

      (* while: code in the input loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

      (* while: code before the input loop *)
      - wp.

        while (true) (inc - k). (* loop over the 64-bit words of PK.seed *)

        (* while: code in the PK.seed loop *)
        - move=> z. auto.
          move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

        (* while: code before the PK.seed loop *)
        - auto. move=> _ _ /= k0. split.
          - exact lt_stop.            (* the PK.seed loop stops once its variant is <= 0 *)
          move=> _ k1. split.
          - exact lt_stop.            (* the input loop stops once its variant is <= 0 *)
          move=> _ k2. split.
          - exact lt_stop.            (* the padding loop stops once its variant is <= 0 *)
          move=> _ l0. exact lt_stop. (* the lane loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __thash_x4 on n bytes per lane always terminates. *)
lemma thash_x4_n_terminates : islossless M.thash_x4_n__thash_x4.
proof.
  proc.                                (* replace M.thash_x4_n__thash_x4 by its body *)
  by call thash_x4_n_inner_terminates. (* SHAKE: thash_x4 on n bytes always terminates *)
qed.

(* (SHAKE) Termination: thash_x4 on 2n bytes per lane always terminates. *)
lemma thash_x4_2n_inner_terminates : islossless M.thash_x4_2n____thash_x4.
proof.
  proc. (* replace M.thash_x4_2n____thash_x4 by its body *)

  while (true) (4 - l). (* loop over the four output lanes *)

  (* while: code in the lane loop *)
  - move=> z.
    wp.

    while (true) (inc - k). (* loop over the 64-bit words of one lane *)

    (* while: code in the word loop *)
    - move=> z0. auto.
      move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

    (* while: code before the word loop *)
    - auto. move=> &hr [_ <-] /= k0. split.
      - exact lt_stop.         (* the word loop stops once its variant is <= 0 *)
      move=> _. exact lt_incr. (* l grows by one, so the lane variant shrinks *)

  (* while: code before the lane loop *)
  - wp. call keccakf1600_avx2x4_ll. (* SHAKE: the 4-way permutation always terminates *)

    while (true) (25 - k). (* loop over the remaining words of the state, up to word 25 *)

    (* while: code in the padding loop *)
    - move=> z. auto.
      move=> &hr [_ <-]. rewrite if_same. (* both branches of the padding check ... *)
      exact lt_incr.                      (* ... add one to k, so the variant shrinks *)

    (* while: code before the padding loop *)
    - wp.

      while (true) (inc - k). (* loop over the 64-bit words of the four 2n-byte inputs *)

      (* while: code in the input loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

      (* while: code before the input loop *)
      - wp.

        while (true) (inc - k). (* loop over the 64-bit words of PK.seed *)

        (* while: code in the PK.seed loop *)
        - move=> z. auto.
          move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

        (* while: code before the PK.seed loop *)
        - auto. move=> _ _ /= k0. split.
          - exact lt_stop.            (* the PK.seed loop stops once its variant is <= 0 *)
          move=> _ k1. split.
          - exact lt_stop.            (* the input loop stops once its variant is <= 0 *)
          move=> _ k2. split.
          - exact lt_stop.            (* the padding loop stops once its variant is <= 0 *)
          move=> _ l0. exact lt_stop. (* the lane loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __thash_x4 on 2n bytes per lane always terminates. *)
lemma thash_x4_2n_terminates : islossless M.thash_x4_2n__thash_x4.
proof.
  proc.                                 (* replace M.thash_x4_2n__thash_x4 by its body *)
  by call thash_x4_2n_inner_terminates. (* SHAKE: thash_x4 on 2n bytes always terminates *)
qed.

end HashShakeT.

(* ==================================================================== *)
(* Hash, for the SHA2 parameter sets with n = 16 (SLH-DSA-SHA2-128s/f). *)
abstract theory HashSha2sT.

clone import BaseSha2sT.BaseSha2sT as B.
import R.
import Array_adrsc_fors WArray_adrsc_fors Array_fors_kpad8_bytes
 WArray_fors_kpad8_bytes Array_fors_roots Array_fors_sig WArray_fors_sig
 Array_fors_tree_bytes Array_ht_sig Array_idx_leaf_len Array_idx_tree_len
 Array_md_len Array_mgf1_out256 Array_spx_k Array_spx_m Array_spx_sig
 Array_xmss_sig WArray_xmss_sig Array_xmss_stack_bytes WArray_xmss_stack_bytes
 Array_xmss_tree_bytes WArray_xmss_tree_bytes.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: PRF_msg(SK.prf, opt_rand, M') with M' = toByte(0, 1)
   || toByte(|ctx|, 1) || ctx || M read from memory: the randomizer R of
   Algorithm 19 line 3. SHAKE256 for SHAKE, HMAC-SHA-256 (n = 16) or HMAC-
   SHA-512 (n = 24, 32) for SHA2.

   formosa-xmss: none (XMSS derives r with its PRF,
   Correctness_Hash.prf_correctness, and has no HMAC); the memory reading is
   the one of hash_message_correct. *)

(* (SHA2-128) Termination: __PRF_msg always terminates. *)
lemma PRF_msg_terminates : islossless M.__PRF_msg.
proof. admit. qed.

(* (SHA2-128) Correctness: if __PRF_msg terminates, its result is the one of
   the specification (partial correctness). *)
lemma PRF_msg_correct (_sk_prf _opt_rand _msg : bytes) :
  hoare [ M.__PRF_msg :
       to_list skprf = _sk_prf
    /\ to_list optrand = _opt_rand
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = PRF_msg R.p _sk_prf _opt_rand _msg ].
proof. admit. qed.

(* (SHA2-128) Completeness: __PRF_msg always terminates, with the result of
   the specification (total correctness: PRF_msg_terminates and
   PRF_msg_correct together). *)
lemma PRF_msg_complete (_sk_prf _opt_rand _msg : bytes) :
  phoare [ M.__PRF_msg :
       to_list skprf = _sk_prf
    /\ to_list optrand = _opt_rand
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = PRF_msg R.p _sk_prf _opt_rand _msg ] = 1%r.
proof.
  by conseq PRF_msg_terminates (PRF_msg_correct _sk_prf _opt_rand _msg).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: H_msg(R, PK.seed, PK.root, M'), the m-byte digest of
   Algorithms 19 and 20 (line 5 resp. 8): SHAKE256 for SHAKE, MGF1-SHA-256
   (n = 16) or MGF1-SHA-512 (n = 24, 32) of a SHA-2 digest for SHA2.

   formosa-xmss: Correctness_Hash.hash_message_correct (__hash_message ~
   M_Hash.hash): the reading of the message from memory carries over; the
   hash differs (and SHA-256 itself is axiomatised there). *)

(* (SHA2-128) Termination: __H_msg always terminates. *)
lemma H_msg_terminates : islossless M.__H_msg.
proof. admit. qed.

(* (SHA2-128) Correctness: if __H_msg terminates, its result is the one of
   the specification (partial correctness). *)
lemma H_msg_correct (_r _pk_seed _pk_root _msg : bytes) :
  hoare [ M.__H_msg :
       to_list r = _r
    /\ to_list pkseed = _pk_seed
    /\ to_list pkroot = _pk_root
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = H_msg R.p _r _pk_seed _pk_root _msg ].
proof. admit. qed.

(* (SHA2-128) Completeness: __H_msg always terminates, with the result of the
   specification (total correctness: H_msg_terminates and H_msg_correct
   together). *)
lemma H_msg_complete (_r _pk_seed _pk_root _msg : bytes) :
  phoare [ M.__H_msg :
       to_list r = _r
    /\ to_list pkseed = _pk_seed
    /\ to_list pkroot = _pk_root
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = H_msg R.p _r _pk_seed _pk_root _msg ] = 1%r.
proof.
  by conseq H_msg_terminates (H_msg_correct _r _pk_seed _pk_root _msg).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: PRF(PK.seed, SK.seed, ADRS): the n-byte secret values
   of WOTS+ (Algorithms 6 and 7) and FORS (Algorithm 14).

   formosa-xmss: Correctness_Hash.prf_keygen_correctness (__prf_keygen ~
   Hash.prf_keygen, PRF(SK.seed, PK.seed || ADRS) of the RFC 8391 errata):
   the closest one. *)

(* (SHA2-128) Termination: __PRF always terminates. *)
lemma PRF_terminates : islossless M.__PRF.
proof. admit. qed.

(* (SHA2-128) Correctness: if __PRF terminates, its result is the one of the
   specification (partial correctness). *)
lemma PRF_correct (_pk_seed _sk_seed : bytes) (_a : adrs) :
  hoare [ M.__PRF :
       cache_ok _pk_seed h_cache
    /\ to_list skseed = _sk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res = PRF R.p _pk_seed _sk_seed _a ].
proof. admit. qed.

(* (SHA2-128) Completeness: __PRF always terminates, with the result of the
   specification (total correctness: PRF_terminates and PRF_correct
   together). *)
lemma PRF_complete (_pk_seed _sk_seed : bytes) (_a : adrs) :
  phoare [ M.__PRF :
       cache_ok _pk_seed h_cache
    /\ to_list skseed = _sk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res = PRF R.p _pk_seed _sk_seed _a ] = 1%r.
proof.
  by conseq PRF_terminates (PRF_correct _pk_seed _sk_seed _a).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: F(PK.seed, ADRS, M_1), the n-byte chaining function of
   WOTS+ (Algorithm 5) and the FORS leaves (Algorithms 15 and 17). The input
   M_1 is the initial content of out (the function hashes in place).

   formosa-xmss: GenChainProof.thash_f_equiv (__thash_f ~ ThashF.thash_f):
   same shape, but RFC 8391 F derives a key and a bitmask with the PRF
   first; SLH-DSA has neither, so the proof gets simpler. *)

(* (SHA2-128) Termination: __F always terminates. *)
lemma F_terminates : islossless M.__F.
proof. admit. qed.

(* (SHA2-128) Correctness: if __F terminates, its result is the one of the
   specification (partial correctness). *)
lemma F_correct (_pk_seed : bytes) (_a : adrs) (_m1 : bytes) :
  hoare [ M.__F :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list out = _m1
    ==>
       to_list res = F R.p _pk_seed _a _m1 ].
proof. admit. qed.

(* (SHA2-128) Completeness: __F always terminates, with the result of the
   specification (total correctness: F_terminates and F_correct together). *)
lemma F_complete (_pk_seed : bytes) (_a : adrs) (_m1 : bytes) :
  phoare [ M.__F :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list out = _m1
    ==>
       to_list res = F R.p _pk_seed _a _m1 ] = 1%r.
proof.
  by conseq F_terminates (F_correct _pk_seed _a _m1).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: H(PK.seed, ADRS, M_2), the 2n-to-n tree hash of XMSS
   (Algorithms 9 and 11) and FORS (Algorithms 15 and 17): M_2 = in1 || in2.

   formosa-xmss: Correctness_Hash.rand_hash_results (__thash_h ~
   Hash.rand_hash): same inputs, minus the two bitmasks and the key of RFC
   8391. *)

(* (SHA2-128) Termination: __H always terminates. *)
lemma H_terminates : islossless M.__H.
proof. admit. qed.

(* (SHA2-128) Correctness: if __H terminates, its result is the one of the
   specification (partial correctness). *)
lemma H_correct (_pk_seed : bytes) (_a : adrs) (_m1 _m2 : bytes) :
  hoare [ M.__H :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list in1 = _m1
    /\ to_list in2 = _m2
    ==>
       to_list res = H R.p _pk_seed _a (_m1 ++ _m2) ].
proof. admit. qed.

(* (SHA2-128) Completeness: __H always terminates, with the result of the
   specification (total correctness: H_terminates and H_correct together). *)
lemma H_complete (_pk_seed : bytes) (_a : adrs) (_m1 _m2 : bytes) :
  phoare [ M.__H :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list in1 = _m1
    /\ to_list in2 = _m2
    ==>
       to_list res = H R.p _pk_seed _a (_m1 ++ _m2) ] = 1%r.
proof.
  by conseq H_terminates (H_correct _pk_seed _a _m1 _m2).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: T_l(PK.seed, ADRS, M_l) for l = len: the compression
   of the len WOTS+ chain ends into the WOTS+ public key (Algorithms 6 and
   8).

   formosa-xmss: none: XMSS compresses the WOTS+ public key with an L-tree
   of H calls (LTReeProof.ltree_correct), SLH-DSA with one call of T_len. *)

(* (SHA2-128) Termination: __T_len always terminates. *)
lemma T_len_terminates : islossless M.__T_len.
proof. admit. qed.

(* (SHA2-128) Correctness: if __T_len terminates, its result is the one of
   the specification (partial correctness). *)
lemma T_len_correct (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  hoare [ M.__T_len :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list chains = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ].
proof. admit. qed.

(* (SHA2-128) Completeness: __T_len always terminates, with the result of the
   specification (total correctness: T_len_terminates and T_len_correct
   together). *)
lemma T_len_complete (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  phoare [ M.__T_len :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list chains = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ] = 1%r.
proof.
  by conseq T_len_terminates (T_len_correct _pk_seed _a _ml).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: T_l(PK.seed, ADRS, M_l) for l = k: the compression of
   the k FORS roots into the FORS public key (Algorithm 17, line 24).

   formosa-xmss: none (XMSS has no FORS). *)

(* (SHA2-128) Termination: __T_k always terminates. *)
lemma T_k_terminates : islossless M.__T_k.
proof. admit. qed.

(* (SHA2-128) Correctness: if __T_k terminates, its result is the one of the
   specification (partial correctness). *)
lemma T_k_correct (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  hoare [ M.__T_k :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list roots = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ].
proof. admit. qed.

(* (SHA2-128) Completeness: __T_k always terminates, with the result of the
   specification (total correctness: T_k_terminates and T_k_correct
   together). *)
lemma T_k_complete (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  phoare [ M.__T_k :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list roots = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ] = 1%r.
proof.
  by conseq T_k_terminates (T_k_correct _pk_seed _a _ml).
qed.

(* ------------------------------------------------------------------ *)
(* The parallel hashes of SHA2 (eight SHA-256 states in parallel, on 8-way
   AVX2 vectors): f_x8 computes F (or PRF) on eight lanes at once, H_lanes
   computes H on eight lanes for FORS, and H_adrs, H_children and H_digests
   are the three steps of H on eight lanes for the XMSS/FORS trees. The
   state caches copy the SHA-256 state cached for PK.seed into the eight
   lanes. *)

(* (SHA2-128) Termination: __sha256_x8_state_cache always terminates. *)
lemma sha256_x8_state_cache_terminates : islossless M.__sha256_x8_state_cache.
proof.
  proc. (* replace M.__sha256_x8_state_cache by its body *)

  while (true) (inc - i). (* loop over the 32-bit words of the cached state *)

  (* while: code in the word loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the word loop *)
  - auto. move=> &hr _ /= i0.
    exact lt_stop. (* the word loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __H_state_cache always terminates. *)
lemma H_state_cache_terminates : islossless M.__H_state_cache.
proof.
  proc.         (* replace M.__H_state_cache by its body *)
  unroll for 2. (* write out the copies of the eight state words *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __F_x8 always terminates. *)
lemma F_x8_terminates : islossless M.__F_x8.
proof. admit. qed.

(* (SHA2-128) Termination: f_x8 always terminates. *)
lemma f_x8_terminates : islossless M.f_x8.
proof.
  proc.                    (* replace M.f_x8 by its body *)
  by call F_x8_terminates. (* HASH: F_x8 always terminates *)
qed.

(* (SHA2-128) Termination: __H_lanes always terminates. *)
lemma H_lanes_terminates : islossless M.__H_lanes.
proof. admit. qed.

(* (SHA2-128) Termination: __H_adrs always terminates. *)
lemma H_adrs_terminates : islossless M.__H_adrs.
proof. admit. qed.

(* (SHA2-128) Termination: __H_children always terminates. *)
lemma H_children_terminates : islossless M.__H_children.
proof. admit. qed.

(* (SHA2-128) Termination: __H_digests always terminates. *)
lemma H_digests_terminates : islossless M.__H_digests.
proof. admit. qed.

end HashSha2sT.

(* ==================================================================== *)
(* Hash, for the SHA2 parameter sets with n = 24 and 32 (SLH-DSA-
   SHA2-192s/f, -256s/f). *)
abstract theory HashSha2lT.

clone import BaseSha2lT.BaseSha2lT as B.
import R.
import Array_adrsc_2n WArray_adrsc_2n Array_adrsc_fors WArray_adrsc_fors
 Array_adrsc_n WArray_adrsc_n Array_adrsc_wots WArray_adrsc_wots
 Array_fors_kpad_bytes WArray_fors_kpad_bytes Array_fors_roots Array_fors_sig
 WArray_fors_sig Array_fors_tree_bytes Array_hmac512_bytes
 WArray_hmac512_bytes Array_ht_sig Array_idx_leaf_len Array_idx_tree_len
 Array_lanes2_bytes WArray_lanes2_bytes Array_md_len Array_mgf1_seed512
 Array_seeds_bytes Array_sk_bytes WArray_sk_bytes Array_spx_k Array_spx_len
 Array_spx_len1 Array_spx_m Array_spx_n WArray_spx_n Array_spx_sig
 Array_wots_lanes Array_wots_lanes8_bytes WArray_wots_lanes8_bytes
 Array_wots_lanes_bytes WArray_wots_lanes_bytes Array_wots_sig WArray_wots_sig
 Array_wots_sig8 WArray_wots_sig8 Array_xmss_sig WArray_xmss_sig
 Array_xmss_stack_bytes WArray_xmss_stack_bytes Array_xmss_tree_bytes
 WArray_xmss_tree_bytes.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: PRF_msg(SK.prf, opt_rand, M') with M' = toByte(0, 1)
   || toByte(|ctx|, 1) || ctx || M read from memory: the randomizer R of
   Algorithm 19 line 3. SHAKE256 for SHAKE, HMAC-SHA-256 (n = 16) or HMAC-
   SHA-512 (n = 24, 32) for SHA2.

   formosa-xmss: none (XMSS derives r with its PRF,
   Correctness_Hash.prf_correctness, and has no HMAC); the memory reading is
   the one of hash_message_correct. *)

(* (SHA2-192/256) Termination: __PRF_msg always terminates. *)
lemma PRF_msg_terminates : islossless M.__PRF_msg.
proof. admit. qed.

(* (SHA2-192/256) Correctness: if __PRF_msg terminates, its result is the one
   of the specification (partial correctness). *)
lemma PRF_msg_correct (_sk_prf _opt_rand _msg : bytes) :
  hoare [ M.__PRF_msg :
       to_list skprf = _sk_prf
    /\ to_list optrand = _opt_rand
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = PRF_msg R.p _sk_prf _opt_rand _msg ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __PRF_msg always terminates, with the result
   of the specification (total correctness: PRF_msg_terminates and
   PRF_msg_correct together). *)
lemma PRF_msg_complete (_sk_prf _opt_rand _msg : bytes) :
  phoare [ M.__PRF_msg :
       to_list skprf = _sk_prf
    /\ to_list optrand = _opt_rand
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = PRF_msg R.p _sk_prf _opt_rand _msg ] = 1%r.
proof.
  by conseq PRF_msg_terminates (PRF_msg_correct _sk_prf _opt_rand _msg).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: H_msg(R, PK.seed, PK.root, M'), the m-byte digest of
   Algorithms 19 and 20 (line 5 resp. 8): SHAKE256 for SHAKE, MGF1-SHA-256
   (n = 16) or MGF1-SHA-512 (n = 24, 32) of a SHA-2 digest for SHA2.

   formosa-xmss: Correctness_Hash.hash_message_correct (__hash_message ~
   M_Hash.hash): the reading of the message from memory carries over; the
   hash differs (and SHA-256 itself is axiomatised there). *)

(* (SHA2-192/256) Termination: __H_msg always terminates. *)
lemma H_msg_terminates : islossless M.__H_msg.
proof. admit. qed.

(* (SHA2-192/256) Correctness: if __H_msg terminates, its result is the one
   of the specification (partial correctness). *)
lemma H_msg_correct (_r _pk_seed _pk_root _msg : bytes) :
  hoare [ M.__H_msg :
       to_list r = _r
    /\ to_list pkseed = _pk_seed
    /\ to_list pkroot = _pk_root
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = H_msg R.p _r _pk_seed _pk_root _msg ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __H_msg always terminates, with the result of
   the specification (total correctness: H_msg_terminates and H_msg_correct
   together). *)
lemma H_msg_complete (_r _pk_seed _pk_root _msg : bytes) :
  phoare [ M.__H_msg :
       to_list r = _r
    /\ to_list pkseed = _pk_seed
    /\ to_list pkroot = _pk_root
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = H_msg R.p _r _pk_seed _pk_root _msg ] = 1%r.
proof.
  by conseq H_msg_terminates (H_msg_correct _r _pk_seed _pk_root _msg).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: PRF(PK.seed, SK.seed, ADRS): the n-byte secret values
   of WOTS+ (Algorithms 6 and 7) and FORS (Algorithm 14).

   formosa-xmss: Correctness_Hash.prf_keygen_correctness (__prf_keygen ~
   Hash.prf_keygen, PRF(SK.seed, PK.seed || ADRS) of the RFC 8391 errata):
   the closest one. *)

(* (SHA2-192/256) Termination: __PRF always terminates. *)
lemma PRF_terminates : islossless M.__PRF.
proof. admit. qed.

(* (SHA2-192/256) Correctness: if __PRF terminates, its result is the one of
   the specification (partial correctness). *)
lemma PRF_correct (_pk_seed _sk_seed : bytes) (_a : adrs) :
  hoare [ M.__PRF :
       cache_ok _pk_seed h_cache
    /\ to_list skseed = _sk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res = PRF R.p _pk_seed _sk_seed _a ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __PRF always terminates, with the result of
   the specification (total correctness: PRF_terminates and PRF_correct
   together). *)
lemma PRF_complete (_pk_seed _sk_seed : bytes) (_a : adrs) :
  phoare [ M.__PRF :
       cache_ok _pk_seed h_cache
    /\ to_list skseed = _sk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res = PRF R.p _pk_seed _sk_seed _a ] = 1%r.
proof.
  by conseq PRF_terminates (PRF_correct _pk_seed _sk_seed _a).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: F(PK.seed, ADRS, M_1), the n-byte chaining function of
   WOTS+ (Algorithm 5) and the FORS leaves (Algorithms 15 and 17). The input
   M_1 is the initial content of out (the function hashes in place).

   formosa-xmss: GenChainProof.thash_f_equiv (__thash_f ~ ThashF.thash_f):
   same shape, but RFC 8391 F derives a key and a bitmask with the PRF
   first; SLH-DSA has neither, so the proof gets simpler. *)

(* (SHA2-192/256) Termination: __F always terminates. *)
lemma F_terminates : islossless M.__F.
proof. admit. qed.

(* (SHA2-192/256) Correctness: if __F terminates, its result is the one of
   the specification (partial correctness). *)
lemma F_correct (_pk_seed : bytes) (_a : adrs) (_m1 : bytes) :
  hoare [ M.__F :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list out = _m1
    ==>
       to_list res = F R.p _pk_seed _a _m1 ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __F always terminates, with the result of the
   specification (total correctness: F_terminates and F_correct together). *)
lemma F_complete (_pk_seed : bytes) (_a : adrs) (_m1 : bytes) :
  phoare [ M.__F :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list out = _m1
    ==>
       to_list res = F R.p _pk_seed _a _m1 ] = 1%r.
proof.
  by conseq F_terminates (F_correct _pk_seed _a _m1).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: H(PK.seed, ADRS, M_2), the 2n-to-n tree hash of XMSS
   (Algorithms 9 and 11) and FORS (Algorithms 15 and 17): M_2 = in1 || in2.

   formosa-xmss: Correctness_Hash.rand_hash_results (__thash_h ~
   Hash.rand_hash): same inputs, minus the two bitmasks and the key of RFC
   8391. *)

(* (SHA2-192/256) Termination: __H always terminates. *)
lemma H_terminates : islossless M.__H.
proof. admit. qed.

(* (SHA2-192/256) Correctness: if __H terminates, its result is the one of
   the specification (partial correctness). *)
lemma H_correct (_pk_seed : bytes) (_a : adrs) (_m1 _m2 : bytes) :
  hoare [ M.__H :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list in1 = _m1
    /\ to_list in2 = _m2
    ==>
       to_list res = H R.p _pk_seed _a (_m1 ++ _m2) ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __H always terminates, with the result of the
   specification (total correctness: H_terminates and H_correct together). *)
lemma H_complete (_pk_seed : bytes) (_a : adrs) (_m1 _m2 : bytes) :
  phoare [ M.__H :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list in1 = _m1
    /\ to_list in2 = _m2
    ==>
       to_list res = H R.p _pk_seed _a (_m1 ++ _m2) ] = 1%r.
proof.
  by conseq H_terminates (H_correct _pk_seed _a _m1 _m2).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: T_l(PK.seed, ADRS, M_l) for l = len: the compression
   of the len WOTS+ chain ends into the WOTS+ public key (Algorithms 6 and
   8).

   formosa-xmss: none: XMSS compresses the WOTS+ public key with an L-tree
   of H calls (LTReeProof.ltree_correct), SLH-DSA with one call of T_len. *)

(* (SHA2-192/256) Termination: __T_len always terminates. *)
lemma T_len_terminates : islossless M.__T_len.
proof. admit. qed.

(* (SHA2-192/256) Correctness: if __T_len terminates, its result is the one
   of the specification (partial correctness). *)
lemma T_len_correct (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  hoare [ M.__T_len :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list chains = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __T_len always terminates, with the result of
   the specification (total correctness: T_len_terminates and T_len_correct
   together). *)
lemma T_len_complete (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  phoare [ M.__T_len :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list chains = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ] = 1%r.
proof.
  by conseq T_len_terminates (T_len_correct _pk_seed _a _ml).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: T_l(PK.seed, ADRS, M_l) for l = k: the compression of
   the k FORS roots into the FORS public key (Algorithm 17, line 24).

   formosa-xmss: none (XMSS has no FORS). *)

(* (SHA2-192/256) Termination: __T_k always terminates. *)
lemma T_k_terminates : islossless M.__T_k.
proof. admit. qed.

(* (SHA2-192/256) Correctness: if __T_k terminates, its result is the one of
   the specification (partial correctness). *)
lemma T_k_correct (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  hoare [ M.__T_k :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list roots = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __T_k always terminates, with the result of
   the specification (total correctness: T_k_terminates and T_k_correct
   together). *)
lemma T_k_complete (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  phoare [ M.__T_k :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list roots = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ] = 1%r.
proof.
  by conseq T_k_terminates (T_k_correct _pk_seed _a _ml).
qed.

(* ------------------------------------------------------------------ *)
(* The parallel hashes of SHA2 (eight SHA-256 states in parallel, on 8-way
   AVX2 vectors): f_x8 computes F (or PRF) on eight lanes at once, H_lanes
   computes H on eight lanes for FORS, and H_adrs, H_children and H_digests
   are the three steps of H on eight lanes for the XMSS/FORS trees. The
   state caches copy the SHA-256 state cached for PK.seed into the eight
   lanes. *)

(* (SHA2-192/256) Termination: __sha256_x8_state_cache always terminates. *)
lemma sha256_x8_state_cache_terminates : islossless M.__sha256_x8_state_cache.
proof.
  proc. (* replace M.__sha256_x8_state_cache by its body *)

  while (true) (inc - i). (* loop over the 32-bit words of the cached state *)

  (* while: code in the word loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the word loop *)
  - auto. move=> &hr _ /= i0.
    exact lt_stop. (* the word loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __H_state_cache always terminates. *)
lemma H_state_cache_terminates : islossless M.__H_state_cache.
proof.
  proc.         (* replace M.__H_state_cache by its body *)
  unroll for 2. (* write out the copies of the eight state words *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __F_x8 always terminates. *)
lemma F_x8_terminates : islossless M.__F_x8.
proof. admit. qed.

(* (SHA2-192/256) Termination: f_x8 always terminates. *)
lemma f_x8_terminates : islossless M.f_x8.
proof.
  proc.                    (* replace M.f_x8 by its body *)
  by call F_x8_terminates. (* HASH: F_x8 always terminates *)
qed.

(* (SHA2-192/256) Termination: __H_lanes always terminates. *)
lemma H_lanes_terminates : islossless M.__H_lanes.
proof. admit. qed.

(* (SHA2-192/256) Termination: __H_adrs always terminates. *)
lemma H_adrs_terminates : islossless M.__H_adrs.
proof. admit. qed.

(* (SHA2-192/256) Termination: __H_children always terminates. *)
lemma H_children_terminates : islossless M.__H_children.
proof. admit. qed.

(* (SHA2-192/256) Termination: __H_digests always terminates. *)
lemma H_digests_terminates : islossless M.__H_digests.
proof. admit. qed.

end HashSha2lT.
