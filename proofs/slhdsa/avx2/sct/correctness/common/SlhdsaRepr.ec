(* SlhdsaRepr.ec: how the values of the Jasmin implementation represent the
   values of the FIPS 205 specification. Definitions only: the lemmas about
   them are supporting lemmas, which come later.

   Byte arrays need no operator: a W8.t ArrayN.t stands for its list of
   bytes, to_list a (the specification's bytes is W8.t list). *)

require import AllCore List IntDiv.
from Jasmin require import JModel_x86.
require import Array3 Array8 Array96 JWordList.
require import Bytes FIPS180_SHA2 FIPS205_Encoding FIPS205_Address FIPS205_External.

(* ------------------------------------------------------------------ *)
(* ADRS: the implementation keeps the eight 32-bit words of section 4.2
   as numbers (adrs.jinc); the specification's ADRS is the 32-byte string
   of their big-endian encodings, which __adrs_to_bytes writes. *)
op adrs_of (a : W32.t Array8.t) : adrs =
  flatten (map (fun (w : W32.t) => toByte (W32.to_uint w) 4) (to_list a)).

(* ------------------------------------------------------------------ *)
(* The tree address (idx_tree of Algorithms 12, 13, 19 and 20): three
   32-bit words, most significant first, as ADRS words 1 to 3 hold it. *)
op tree_of (t : W32.t Array3.t) : int =
  foldl (fun (acc : int) (w : W32.t) => acc * W32.modulus + W32.to_uint w) 0 (to_list t).

(* ------------------------------------------------------------------ *)
(* The message M' = toByte(0, 1) || toByte(|ctx|, 1) || ctx || M of
   Algorithms 22 and 24 (pure_message), with ctx and M read from memory. *)
op ctx_msg (mem : global_mem_t) (ctx_ptr ctx_len msg_ptr msg_len : W64.t) : bytes =
  pure_message (memread mem (W64.to_uint ctx_ptr) (W64.to_uint ctx_len))
               (memread mem (W64.to_uint msg_ptr) (W64.to_uint msg_len)).

(* ------------------------------------------------------------------ *)
(* The SHA2 state caches. The SHA2 instantiations of PRF, F, H and T_l
   (section 11.2) hash PK.seed || toByte(0, 64 - n) (SHA-256) or
   PK.seed || toByte(0, 128 - n) (SHA-512, H and T_l for n = 24, 32) first:
   one whole block, the same in every call. The implementation compresses
   it once (init_cache) and passes the 96-byte cache: bytes 0 to 31 hold
   the eight SHA-256 state words, bytes 32 to 95 the eight SHA-512 state
   words, each word in memory order (little-endian). *)

(* the SHA-256 state after the block PK.seed || toByte(0, 64 - n) *)
op sha256_seed_state (pk_seed : bytes) : W32.t list =
  SHA256.compress SHA256.H0_256
    (head [] (SHA256.parse (pk_seed ++ zeros (64 - size pk_seed)))).

(* the SHA-512 state after the block PK.seed || toByte(0, 128 - n) *)
op sha512_seed_state (pk_seed : bytes) : W64.t list =
  SHA512.compress SHA512.H0_512
    (head [] (SHA512.parse (pk_seed ++ zeros (128 - size pk_seed)))).

(* the first 32 bytes of the cache hold the SHA-256 state of PK.seed *)
op cache256_ok (pk_seed : bytes) (c : W8.t Array96.t) : bool =
  take 32 (to_list c) = flatten (map W4u8.to_list (sha256_seed_state pk_seed)).

(* the last 64 bytes of the cache hold the SHA-512 state of PK.seed *)
op cache512_ok (pk_seed : bytes) (c : W8.t Array96.t) : bool =
  drop 32 (to_list c) = flatten (map W8u8.to_list (sha512_seed_state pk_seed)).
