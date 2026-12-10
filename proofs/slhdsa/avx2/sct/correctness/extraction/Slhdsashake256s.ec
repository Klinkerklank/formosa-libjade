require import AllCore IntDiv CoreMap List Distr.

from Jasmin require import JModel_x86.

import SLH64.

require import
Array1 Array2 Array3 Array4 Array5 Array6 Array7 Array8 Array12 Array22
Array24 Array25 Array32 Array39 Array47 Array64 Array67 Array68 Array96
Array128 Array256 Array704 Array768 Array2144 Array2176 Array2400 Array8576
Array10560 Array16352 Array19200 Array29792 Array1048544 WArray1 WArray2
WArray7 WArray12 WArray16 WArray32 WArray39 WArray40 WArray47 WArray48
WArray64 WArray88 WArray96 WArray128 WArray160 WArray192 WArray200 WArray224
WArray256 WArray268 WArray272 WArray704 WArray768 WArray800 WArray2144
WArray2176 WArray2400 WArray8576 WArray10560 WArray16352 WArray19200
WArray29792 WArray1048544.

abbrev thash_x4_2n__THASH_X4_PAD_9F =
(W256.of_int
(-57896044618658097514056787839663509855088730943769228312827222930916928126945)
).

abbrev thash_x4_2n__THASH_X4_PAD_80 =
(W256.of_int
(-57896044618658097708646941636650613544546956437755979579936703605971808681984)
).

abbrev thash_x4_2n__THASH_X4_PAD_1F =
(W256.of_int 194590153796987103689458225493986751267109480675054880555039).

abbrev thash_x4_2n__THASH_X4_KP =
(W256.of_int
5450820237222206703062404783538972426548144931480131216557297728616096891008).

abbrev thash_x4_2n__THASH_X4_BSWAP32 =
(W256.of_int
5450820224535587589046646557282624883716316803370763927244989279700374323715).

abbrev thash_x4_n_kp__THASH_X4_PAD_9F =
(W256.of_int
(-57896044618658097514056787839663509855088730943769228312827222930916928126945)
).

abbrev thash_x4_n_kp__THASH_X4_PAD_80 =
(W256.of_int
(-57896044618658097708646941636650613544546956437755979579936703605971808681984)
).

abbrev thash_x4_n_kp__THASH_X4_PAD_1F =
(W256.of_int 194590153796987103689458225493986751267109480675054880555039).

abbrev thash_x4_n_kp__THASH_X4_KP =
(W256.of_int
5450820237222206703062404783538972426548144931480131216557297728616096891008).

abbrev thash_x4_n_kp__THASH_X4_BSWAP32 =
(W256.of_int
5450820224535587589046646557282624883716316803370763927244989279700374323715).

abbrev thash_x4_n__THASH_X4_PAD_9F =
(W256.of_int
(-57896044618658097514056787839663509855088730943769228312827222930916928126945)
).

abbrev thash_x4_n__THASH_X4_PAD_80 =
(W256.of_int
(-57896044618658097708646941636650613544546956437755979579936703605971808681984)
).

abbrev thash_x4_n__THASH_X4_PAD_1F =
(W256.of_int 194590153796987103689458225493986751267109480675054880555039).

abbrev thash_x4_n__THASH_X4_KP =
(W256.of_int
5450820237222206703062404783538972426548144931480131216557297728616096891008).

abbrev thash_x4_n__THASH_X4_BSWAP32 =
(W256.of_int
5450820224535587589046646557282624883716316803370763927244989279700374323715).

abbrev rOL8 =
((Array1.of_list witness<:W256.t>)
[(W256.of_int
 13620818001941277694121380808605999856886653716761013959207994299728839901191
 )]
).

abbrev rOL56 =
((Array1.of_list witness<:W256.t>)
[(W256.of_int
 10910488462195273559651782724632284871561478246514020268633800075540923875841
 )]
).

abbrev kECCAK_RHOTATES_RIGHT =
((Array6.of_list witness<:W256.t>)
[(W256.of_int 144373339913893657577751063007562604548177214458152943091773);
(W256.of_int 232252764209307188274174373867837442080505530800860351692863);
(W256.of_int 156927543384667019098616994515559168111335794127330162507795);
(W256.of_int 351517697181654122777866749001917765472957616589092975280182);
(W256.of_int 276192476357013953622045746931053922384479139705868246843454);
(W256.of_int 313855086769334038206421612937983674734430261968315659321364)]).

abbrev kECCAK_RHOTATES_LEFT =
((Array6.of_list witness<:W256.t>)
[(W256.of_int 257361171150853911329517531560668107745210100483895842570243);
(W256.of_int 169481746855440380633094220700393270212881784141188433969153);
(W256.of_int 244806967680080549808651600052671544182051520814718623154221);
(W256.of_int 50216813883093446129401845566312946820429698352955810381834);
(W256.of_int 125542034707733615285222847637176789908908175236180538818562);
(W256.of_int 87879424295413530700846981630247037558957052973733126340652)]).

abbrev kECCAK1600_RC =
((Array24.of_list witness<:W64.t>)
[(W64.of_int 1); (W64.of_int 32898); (W64.of_int (-9223372036854742902));
(W64.of_int (-9223372034707259392)); (W64.of_int 32907);
(W64.of_int 2147483649); (W64.of_int (-9223372034707259263));
(W64.of_int (-9223372036854743031)); (W64.of_int 138); (W64.of_int 136);
(W64.of_int 2147516425); (W64.of_int 2147483658); (W64.of_int 2147516555);
(W64.of_int (-9223372036854775669)); (W64.of_int (-9223372036854742903));
(W64.of_int (-9223372036854743037)); (W64.of_int (-9223372036854743038));
(W64.of_int (-9223372036854775680)); (W64.of_int 32778);
(W64.of_int (-9223372034707292150)); (W64.of_int (-9223372034707259263));
(W64.of_int (-9223372036854742912)); (W64.of_int 2147483649);
(W64.of_int (-9223372034707259384))]).

module M = {
  proc __adrs_to_bytes (bytes:W8.t Array32.t, adrs:W32.t Array8.t) : 
  W8.t Array32.t = {
    var i:int;
    var temp:W32.t;
    i <- 0;
    while ((i < 8)) {
      temp <- adrs.[i];
      temp <- (BSWAP_32 temp);
      bytes <-
      (Array32.init
      (WArray32.get8
      (WArray32.set32 (WArray32.init8 (fun i_0 => bytes.[i_0])) i temp)));
      i <- (i + 1);
    }
    return bytes;
  }
  proc __adrs_init (adrs:W32.t Array8.t) : W32.t Array8.t = {
    var i:int;
    i <- 0;
    while ((i < 4)) {
      adrs <-
      (Array8.init
      (WArray32.get32
      (WArray32.set64 (WArray32.init32 (fun i_0 => adrs.[i_0])) i
      (W64.of_int 0))));
      i <- (i + 1);
    }
    return adrs;
  }
  proc __adrs_clone (adrs_new:W32.t Array8.t, adrs:W32.t Array8.t) : 
  W32.t Array8.t = {
    var i:int;
    i <- 0;
    while ((i < 4)) {
      adrs_new <-
      (Array8.init
      (WArray32.get32
      (WArray32.set64 (WArray32.init32 (fun i_0 => adrs_new.[i_0])) i
      (get64 (WArray32.init32 (fun i_0 => adrs.[i_0])) i))));
      i <- (i + 1);
    }
    return adrs_new;
  }
  proc __adrs_set_layer_addr (adrs:W32.t Array8.t, layer:W32.t) : W32.t Array8.t = {
    
    adrs.[0] <- layer;
    return adrs;
  }
  proc __adrs_set_tree_addr (adrs:W32.t Array8.t, tree:W32.t Array3.t) : 
  W32.t Array8.t = {
    var i:int;
    i <- 0;
    while ((i < 3)) {
      adrs.[(1 + i)] <- tree.[i];
      i <- (i + 1);
    }
    return adrs;
  }
  proc __adrs_set_type_and_clear (adrs:W32.t Array8.t, t:int) : W32.t Array8.t = {
    var i:int;
    i <- 2;
    while ((i < 4)) {
      adrs <-
      (Array8.init
      (WArray32.get32
      (WArray32.set64 (WArray32.init32 (fun i_0 => adrs.[i_0])) i
      (W64.of_int 0))));
      i <- (i + 1);
    }
    adrs.[4] <- (W32.of_int t);
    return adrs;
  }
  proc __adrs_set_key_pair_addr (adrs:W32.t Array8.t, keypair:W32.t) : 
  W32.t Array8.t = {
    
    adrs.[5] <- keypair;
    return adrs;
  }
  proc __adrs_set_tree_height (adrs:W32.t Array8.t, height:W32.t) : W32.t Array8.t = {
    
    adrs.[6] <- height;
    return adrs;
  }
  proc __adrs_set_tree_index (adrs:W32.t Array8.t, treeindex:W32.t) : 
  W32.t Array8.t = {
    
    adrs.[7] <- treeindex;
    return adrs;
  }
  proc __adrs_get_key_pair_addr (adrs:W32.t Array8.t) : W32.t = {
    var keypair:W32.t;
    keypair <- adrs.[5];
    return keypair;
  }
  proc __adrs_get_tree_index (adrs:W32.t Array8.t) : W32.t = {
    var treeindex:W32.t;
    treeindex <- adrs.[7];
    return treeindex;
  }
  proc __HAS_FEATURE (sELECTION:int, fEATURES:int) : bool = {
    var b:bool;
    b <-
    (((W256.of_int fEATURES) `&` (W256.of_int sELECTION)) <> (W256.of_int 0));
    return b;
  }
  proc __SHLQ (x:W64.t, shbytes:int) : W64.t = {
    
    if ((shbytes <> 0)) {
      x <- (x `<<` (W8.of_int (8 * shbytes)));
    } else {
      
    }
    return x;
  }
  proc __SHLDQ (x:W128.t, shbytes:int) : W128.t = {
    
    if ((shbytes <> 0)) {
      x <- (VPSLLDQ_128 x (W8.of_int shbytes));
    } else {
      
    }
    return x;
  }
  proc __SHLQ_256 (x:W256.t, shbytes:int) : W256.t = {
    
    if ((shbytes <> 0)) {
      x <- (VPSLL_4u64 x (W128.of_int (8 * shbytes)));
    } else {
      
    }
    return x;
  }
  proc __KECCAK_F (pERMUTATION:int) : int = {
    var perm:int;
    perm <- (W256.to_uint ((W256.of_int pERMUTATION) `&` (W256.of_int 255)));
    return perm;
  }
  proc __KECCAK_Fx4 (pERMUTATION:int) : int = {
    var perm:int;
    perm <-
    (W256.to_uint ((W256.of_int pERMUTATION) `&` (W256.of_int 65280)));
    return perm;
  }
  proc keccakf1600_index (x:int, y:int) : int = {
    var r:int;
    r <- ((x %% 5) + (5 * (y %% 5)));
    return r;
  }
  proc keccakf1600_rho_offsets (i:int) : int = {
    var r:int;
    var x:int;
    var y:int;
    var t:int;
    var z:int;
    r <- 0;
    x <- 1;
    y <- 0;
    t <- 0;
    while ((t < 24)) {
      if ((i = (x + (5 * y)))) {
        r <- ((((t + 1) * (t + 2)) %/ 2) %% 64);
      } else {
        
      }
      z <- (((2 * x) + (3 * y)) %% 5);
      x <- y;
      y <- z;
      t <- (t + 1);
    }
    return r;
  }
  proc keccakf1600_rhotates (x:int, y:int) : int = {
    var r:int;
    var i:int;
    i <@ keccakf1600_index (x, y);
    r <@ keccakf1600_rho_offsets (i);
    return r;
  }
  proc __andn_u64_ref (a:W64.t, b:W64.t) : W64.t = {
    var t:W64.t;
    var hAS_BMI:bool;
    hAS_BMI <@ __HAS_FEATURE (1, ((1 + 2) + 4));
    if (hAS_BMI) {
      t <- ((invw a) `&` b);
    } else {
      t <- a;
      t <- (invw t);
      t <- (t `&` b);
    }
    return t;
  }
  proc __rol_u64_ref (x:W64.t, i:int) : W64.t = {
    var t:W64.t;
    var hAS_BMI2:bool;
    var  _0:bool;
    var  _1:bool;
    hAS_BMI2 <@ __HAS_FEATURE (2, ((1 + 2) + 4));
    if (hAS_BMI2) {
      if ((i <> 0)) {
        t <- (RORX_64 x (W8.of_int ((64 - i) %% 64)));
      } else {
        t <- x;
      }
    } else {
      if ((i <> 0)) {
        ( _0,  _1, t) <- (ROL_64 x (W8.of_int i));
      } else {
        t <- x;
      }
    }
    return t;
  }
  proc __theta_sum_ref (a:W64.t Array25.t) : W64.t Array5.t = {
    var c:W64.t Array5.t;
    var x:int;
    var y:int;
    c <- witness;
    x <- 0;
    while ((x < 5)) {
      c.[x] <- a.[(x + 0)];
      x <- (x + 1);
    }
    y <- 1;
    while ((y < 5)) {
      x <- 0;
      while ((x < 5)) {
        c.[x] <- (c.[x] `^` a.[(x + (y * 5))]);
        x <- (x + 1);
      }
      y <- (y + 1);
    }
    return c;
  }
  proc __theta_rol_ref (c:W64.t Array5.t) : W64.t Array5.t = {
    var aux:W64.t;
    var d:W64.t Array5.t;
    var x:int;
    d <- witness;
    x <- 0;
    while ((x < 5)) {
      d.[x] <- c.[((x + 1) %% 5)];
      aux <@ __rol_u64_ref (d.[x], 1);
      d.[x] <- aux;
      d.[x] <- (d.[x] `^` c.[(((x - 1) + 5) %% 5)]);
      x <- (x + 1);
    }
    return d;
  }
  proc __rol_sum_ref (a:W64.t Array25.t, d:W64.t Array5.t, y:int) : W64.t Array5.t = {
    var aux:W64.t;
    var b:W64.t Array5.t;
    var x:int;
    var x_:int;
    var y_:int;
    var r:int;
    b <- witness;
    x <- 0;
    while ((x < 5)) {
      x_ <- ((x + (3 * y)) %% 5);
      y_ <- x;
      r <@ keccakf1600_rhotates (x_, y_);
      b.[x] <- a.[(x_ + (y_ * 5))];
      b.[x] <- (b.[x] `^` d.[x_]);
      aux <@ __rol_u64_ref (b.[x], r);
      b.[x] <- aux;
      x <- (x + 1);
    }
    return b;
  }
  proc __set_row_ref (e:W64.t Array25.t, b:W64.t Array5.t, y:int) : W64.t Array25.t = {
    var x:int;
    var x1:int;
    var x2:int;
    var t:W64.t;
    x <- 0;
    while ((x < 5)) {
      x1 <- ((x + 1) %% 5);
      x2 <- ((x + 2) %% 5);
      t <@ __andn_u64_ref (b.[x1], b.[x2]);
      t <- (t `^` b.[x]);
      e.[(x + (y * 5))] <- t;
      x <- (x + 1);
    }
    return e;
  }
  proc _pround_ref (e:W64.t Array25.t, a:W64.t Array25.t) : W64.t Array25.t = {
    var c:W64.t Array5.t;
    var d:W64.t Array5.t;
    var y:int;
    var b:W64.t Array5.t;
    b <- witness;
    c <- witness;
    d <- witness;
    c <@ __theta_sum_ref (a);
    d <@ __theta_rol_ref (c);
    y <- 0;
    while ((y < 5)) {
      b <@ __rol_sum_ref (a, d, y);
      e <@ __set_row_ref (e, b, y);
      y <- (y + 1);
    }
    return e;
  }
  proc __keccakf1600_ref (a:W64.t Array25.t) : W64.t Array25.t = {
    var s_e:W64.t Array25.t;
    var e:W64.t Array25.t;
    var rC:W64.t Array24.t;
    var rc:W64.t;
    var c:int;
    rC <- witness;
    e <- witness;
    s_e <- witness;
    e <- s_e;
    c <- 0;
    (* Erased call to spill *)
    e <@ _pround_ref (e, a);
    (a, e) <- (swap_ e a);
    rC <- kECCAK1600_RC;
    rc <- rC.[c];
    e.[0] <- (e.[0] `^` rc);
    a <@ _pround_ref (a, e);
    (a, e) <- (swap_ e a);
    rC <- kECCAK1600_RC;
    rc <- rC.[(c + 1)];
    a.[0] <- (a.[0] `^` rc);
    (* Erased call to unspill *)
    c <- (c + 2);
    while ((c < (24 - 1))) {
      (* Erased call to spill *)
      e <@ _pround_ref (e, a);
      (a, e) <- (swap_ e a);
      rC <- kECCAK1600_RC;
      rc <- rC.[c];
      e.[0] <- (e.[0] `^` rc);
      a <@ _pround_ref (a, e);
      (a, e) <- (swap_ e a);
      rC <- kECCAK1600_RC;
      rc <- rC.[(c + 1)];
      a.[0] <- (a.[0] `^` rc);
      (* Erased call to unspill *)
      c <- (c + 2);
    }
    return a;
  }
  proc _keccakf1600_ref (a:W64.t Array25.t) : W64.t Array25.t = {
    
    a <@ __keccakf1600_ref (a);
    return a;
  }
  proc __pround_basic_inlined (e:W64.t Array25.t, a:W64.t Array25.t) : 
  W64.t Array25.t = {
    var c679:W64.t Array5.t;
    var x682:W64.t;
    var t684:W64.t;
    var t685:W64.t;
    var d762:W64.t Array5.t;
    var x687:W64.t;
    var t689:W64.t;
    var t690:W64.t;
    var x692:W64.t;
    var t694:W64.t;
    var t695:W64.t;
    var x697:W64.t;
    var t699:W64.t;
    var t700:W64.t;
    var x702:W64.t;
    var t704:W64.t;
    var t705:W64.t;
    var t708:W64.t;
    var b0712:W64.t;
    var t715:W64.t;
    var x717:W64.t;
    var b1720:W64.t;
    var t723:W64.t;
    var x725:W64.t;
    var b2728:W64.t;
    var t731:W64.t;
    var x733:W64.t;
    var b3736:W64.t;
    var t739:W64.t;
    var x741:W64.t;
    var b4744:W64.t;
    var t745:W64.t;
    var t746:W64.t;
    var t747:W64.t;
    var t748:W64.t;
    var t749:W64.t;
    var t750:W64.t;
    var t751:W64.t;
    var t752:W64.t;
    var t753:W64.t;
    var t754:W64.t;
    var t755:W64.t;
    var t756:W64.t;
    var t757:W64.t;
    var t758:W64.t;
    var t759:W64.t;
    var t760:W64.t;
    var t763:W64.t;
    var x765:W64.t;
    var t767:W64.t;
    var t771:W64.t;
    var x773:W64.t;
    var b1776:W64.t;
    var t779:W64.t;
    var x781:W64.t;
    var b2784:W64.t;
    var t787:W64.t;
    var x789:W64.t;
    var b3792:W64.t;
    var t795:W64.t;
    var x797:W64.t;
    var b4800:W64.t;
    var t801:W64.t;
    var t802:W64.t;
    var t803:W64.t;
    var t804:W64.t;
    var t805:W64.t;
    var t806:W64.t;
    var t807:W64.t;
    var t808:W64.t;
    var t809:W64.t;
    var t810:W64.t;
    var t811:W64.t;
    var t812:W64.t;
    var t813:W64.t;
    var t814:W64.t;
    var t815:W64.t;
    var t816:W64.t;
    var t819:W64.t;
    var x821:W64.t;
    var b0824:W64.t;
    var t827:W64.t;
    var x829:W64.t;
    var b1832:W64.t;
    var t835:W64.t;
    var x837:W64.t;
    var b2840:W64.t;
    var t843:W64.t;
    var x845:W64.t;
    var b3848:W64.t;
    var t851:W64.t;
    var x853:W64.t;
    var b4856:W64.t;
    var t857:W64.t;
    var t858:W64.t;
    var t859:W64.t;
    var t860:W64.t;
    var t861:W64.t;
    var t862:W64.t;
    var t863:W64.t;
    var t864:W64.t;
    var t865:W64.t;
    var t866:W64.t;
    var u867:W64.t;
    var u868:W64.t;
    var t869:W64.t;
    var t870:W64.t;
    var t871:W64.t;
    var t872:W64.t;
    var t873:W64.t;
    var t874:W64.t;
    var t877:W64.t;
    var x879:W64.t;
    var b0882:W64.t;
    var t885:W64.t;
    var x887:W64.t;
    var b1890:W64.t;
    var t893:W64.t;
    var x895:W64.t;
    var b2898:W64.t;
    var t901:W64.t;
    var x903:W64.t;
    var b3906:W64.t;
    var t909:W64.t;
    var x911:W64.t;
    var b4914:W64.t;
    var t915:W64.t;
    var t916:W64.t;
    var t917:W64.t;
    var t918:W64.t;
    var t919:W64.t;
    var t920:W64.t;
    var t921:W64.t;
    var t922:W64.t;
    var t923:W64.t;
    var t924:W64.t;
    var u925:W64.t;
    var u926:W64.t;
    var t927:W64.t;
    var t928:W64.t;
    var t929:W64.t;
    var t930:W64.t;
    var t931:W64.t;
    var t932:W64.t;
    var t935:W64.t;
    var x937:W64.t;
    var b0940:W64.t;
    var t943:W64.t;
    var x945:W64.t;
    var b1948:W64.t;
    var t951:W64.t;
    var x953:W64.t;
    var b2956:W64.t;
    var t959:W64.t;
    var x961:W64.t;
    var b3964:W64.t;
    var t967:W64.t;
    var x969:W64.t;
    var b4972:W64.t;
    var t973:W64.t;
    var t974:W64.t;
    var t975:W64.t;
    var t976:W64.t;
    var u977:W64.t;
    var u978:W64.t;
    var t979:W64.t;
    var t980:W64.t;
    var t981:W64.t;
    var t982:W64.t;
    var t983:W64.t;
    var t984:W64.t;
    var t985:W64.t;
    var t986:W64.t;
    var t987:W64.t;
    var t988:W64.t;
    var t989:W64.t;
    var t990:W64.t;
    var  _0:bool;
    var  _1:bool;
    var  _2:bool;
    var  _3:bool;
    var  _4:bool;
    var  _5:bool;
    var  _6:bool;
    var  _7:bool;
    var  _8:bool;
    var  _9:bool;
    var  _10:bool;
    var  _11:bool;
    var  _12:bool;
    var  _13:bool;
    var  _14:bool;
    var  _15:bool;
    var  _16:bool;
    var  _17:bool;
    var  _18:bool;
    var  _19:bool;
    var  _20:bool;
    var  _21:bool;
    var  _22:bool;
    var  _23:bool;
    var  _24:bool;
    var  _25:bool;
    var  _26:bool;
    var  _27:bool;
    var  _28:bool;
    var  _29:bool;
    var  _30:bool;
    var  _31:bool;
    var  _32:bool;
    var  _33:bool;
    var  _34:bool;
    var  _35:bool;
    var  _36:bool;
    var  _37:bool;
    var  _38:bool;
    var  _39:bool;
    var  _40:bool;
    var  _41:bool;
    var  _42:bool;
    var  _43:bool;
    var  _44:bool;
    var  _45:bool;
    var  _46:bool;
    var  _47:bool;
    var  _48:bool;
    var  _49:bool;
    var  _50:bool;
    var  _51:bool;
    var  _52:bool;
    var  _53:bool;
    var  _54:bool;
    var  _55:bool;
    var  _56:bool;
    var  _57:bool;
    c679 <- witness;
    d762 <- witness;
    c679.[0] <- a.[0];
    c679.[1] <- a.[1];
    c679.[2] <- a.[2];
    c679.[3] <- a.[3];
    c679.[4] <- a.[4];
    c679.[0] <- (c679.[0] `^` a.[5]);
    c679.[1] <- (c679.[1] `^` a.[6]);
    c679.[2] <- (c679.[2] `^` a.[7]);
    c679.[3] <- (c679.[3] `^` a.[8]);
    c679.[4] <- (c679.[4] `^` a.[9]);
    c679.[0] <- (c679.[0] `^` a.[10]);
    c679.[1] <- (c679.[1] `^` a.[11]);
    c679.[2] <- (c679.[2] `^` a.[12]);
    c679.[3] <- (c679.[3] `^` a.[13]);
    c679.[4] <- (c679.[4] `^` a.[14]);
    c679.[0] <- (c679.[0] `^` a.[15]);
    c679.[1] <- (c679.[1] `^` a.[16]);
    c679.[2] <- (c679.[2] `^` a.[17]);
    c679.[3] <- (c679.[3] `^` a.[18]);
    c679.[4] <- (c679.[4] `^` a.[19]);
    c679.[0] <- (c679.[0] `^` a.[20]);
    c679.[1] <- (c679.[1] `^` a.[21]);
    c679.[2] <- (c679.[2] `^` a.[22]);
    c679.[3] <- (c679.[3] `^` a.[23]);
    c679.[4] <- (c679.[4] `^` a.[24]);
    x682 <- c679.[1];
    ( _0,  _1, t684) <- (ROL_64 x682 (W8.of_int 1));
    t685 <- (t684 `^` c679.[4]);
    d762.[0] <- t685;
    x687 <- c679.[2];
    ( _2,  _3, t689) <- (ROL_64 x687 (W8.of_int 1));
    t690 <- (t689 `^` c679.[0]);
    d762.[1] <- t690;
    x692 <- c679.[3];
    ( _4,  _5, t694) <- (ROL_64 x692 (W8.of_int 1));
    t695 <- (t694 `^` c679.[1]);
    d762.[2] <- t695;
    x697 <- c679.[4];
    ( _6,  _7, t699) <- (ROL_64 x697 (W8.of_int 1));
    t700 <- (t699 `^` c679.[2]);
    d762.[3] <- t700;
    x702 <- c679.[0];
    ( _8,  _9, t704) <- (ROL_64 x702 (W8.of_int 1));
    t705 <- (t704 `^` c679.[3]);
    d762.[4] <- t705;
    t708 <- a.[0];
    b0712 <- (t708 `^` d762.[0]);
    t715 <- a.[6];
    x717 <- (t715 `^` d762.[1]);
    ( _10,  _11, b1720) <- (ROL_64 x717 (W8.of_int 44));
    t723 <- a.[12];
    x725 <- (t723 `^` d762.[2]);
    ( _12,  _13, b2728) <- (ROL_64 x725 (W8.of_int 43));
    t731 <- a.[18];
    x733 <- (t731 `^` d762.[3]);
    ( _14,  _15, b3736) <- (ROL_64 x733 (W8.of_int 21));
    t739 <- a.[24];
    x741 <- (t739 `^` d762.[4]);
    ( _16,  _17, b4744) <- (ROL_64 x741 (W8.of_int 14));
    t745 <- b1720;
    t746 <- (t745 `|` b2728);
    t747 <- (t746 `^` b0712);
    e.[0] <- t747;
    t748 <- b2728;
    t749 <- (invw t748);
    t750 <- (t749 `|` b3736);
    t751 <- (t750 `^` b1720);
    e.[1] <- t751;
    t752 <- b3736;
    t753 <- (t752 `&` b4744);
    t754 <- (t753 `^` b2728);
    e.[2] <- t754;
    t755 <- b0712;
    t756 <- (t755 `|` b4744);
    t757 <- (t756 `^` b3736);
    e.[3] <- t757;
    t758 <- b0712;
    t759 <- (t758 `&` b1720);
    t760 <- (t759 `^` b4744);
    e.[4] <- t760;
    t763 <- a.[3];
    x765 <- (t763 `^` d762.[3]);
    ( _18,  _19, t767) <- (ROL_64 x765 (W8.of_int 28));
    t771 <- a.[9];
    x773 <- (t771 `^` d762.[4]);
    ( _20,  _21, b1776) <- (ROL_64 x773 (W8.of_int 20));
    t779 <- a.[10];
    x781 <- (t779 `^` d762.[0]);
    ( _22,  _23, b2784) <- (ROL_64 x781 (W8.of_int 3));
    t787 <- a.[16];
    x789 <- (t787 `^` d762.[1]);
    ( _24,  _25, b3792) <- (ROL_64 x789 (W8.of_int 45));
    t795 <- a.[22];
    x797 <- (t795 `^` d762.[2]);
    ( _26,  _27, b4800) <- (ROL_64 x797 (W8.of_int 61));
    t801 <- b1776;
    t802 <- (t801 `|` b2784);
    t803 <- (t802 `^` t767);
    e.[5] <- t803;
    t804 <- b2784;
    t805 <- (t804 `&` b3792);
    t806 <- (t805 `^` b1776);
    e.[6] <- t806;
    t807 <- b4800;
    t808 <- (invw t807);
    t809 <- (t808 `|` b3792);
    t810 <- (t809 `^` b2784);
    e.[7] <- t810;
    t811 <- t767;
    t812 <- (t811 `|` b4800);
    t813 <- (t812 `^` b3792);
    e.[8] <- t813;
    t814 <- t767;
    t815 <- (t814 `&` b1776);
    t816 <- (t815 `^` b4800);
    e.[9] <- t816;
    t819 <- a.[1];
    x821 <- (t819 `^` d762.[1]);
    ( _28,  _29, b0824) <- (ROL_64 x821 (W8.of_int 1));
    t827 <- a.[7];
    x829 <- (t827 `^` d762.[2]);
    ( _30,  _31, b1832) <- (ROL_64 x829 (W8.of_int 6));
    t835 <- a.[13];
    x837 <- (t835 `^` d762.[3]);
    ( _32,  _33, b2840) <- (ROL_64 x837 (W8.of_int 25));
    t843 <- a.[19];
    x845 <- (t843 `^` d762.[4]);
    ( _34,  _35, b3848) <- (ROL_64 x845 (W8.of_int 8));
    t851 <- a.[20];
    x853 <- (t851 `^` d762.[0]);
    ( _36,  _37, b4856) <- (ROL_64 x853 (W8.of_int 18));
    t857 <- b1832;
    t858 <- (t857 `|` b2840);
    t859 <- (t858 `^` b0824);
    e.[10] <- t859;
    t860 <- b2840;
    t861 <- (t860 `&` b3848);
    t862 <- (t861 `^` b1832);
    e.[11] <- t862;
    t863 <- b3848;
    t864 <- (invw t863);
    t865 <- (t864 `&` b4856);
    t866 <- (t865 `^` b2840);
    e.[12] <- t866;
    u867 <- b0824;
    u868 <- (u867 `|` b4856);
    t869 <- b3848;
    t870 <- (invw t869);
    t871 <- (t870 `^` u868);
    e.[13] <- t871;
    t872 <- b0824;
    t873 <- (t872 `&` b1832);
    t874 <- (t873 `^` b4856);
    e.[14] <- t874;
    t877 <- a.[4];
    x879 <- (t877 `^` d762.[4]);
    ( _38,  _39, b0882) <- (ROL_64 x879 (W8.of_int 27));
    t885 <- a.[5];
    x887 <- (t885 `^` d762.[0]);
    ( _40,  _41, b1890) <- (ROL_64 x887 (W8.of_int 36));
    t893 <- a.[11];
    x895 <- (t893 `^` d762.[1]);
    ( _42,  _43, b2898) <- (ROL_64 x895 (W8.of_int 10));
    t901 <- a.[17];
    x903 <- (t901 `^` d762.[2]);
    ( _44,  _45, b3906) <- (ROL_64 x903 (W8.of_int 15));
    t909 <- a.[23];
    x911 <- (t909 `^` d762.[3]);
    ( _46,  _47, b4914) <- (ROL_64 x911 (W8.of_int 56));
    t915 <- b1890;
    t916 <- (t915 `&` b2898);
    t917 <- (t916 `^` b0882);
    e.[15] <- t917;
    t918 <- b2898;
    t919 <- (t918 `|` b3906);
    t920 <- (t919 `^` b1890);
    e.[16] <- t920;
    t921 <- b3906;
    t922 <- (invw t921);
    t923 <- (t922 `|` b4914);
    t924 <- (t923 `^` b2898);
    e.[17] <- t924;
    u925 <- b0882;
    u926 <- (u925 `&` b4914);
    t927 <- b3906;
    t928 <- (invw t927);
    t929 <- (t928 `^` u926);
    e.[18] <- t929;
    t930 <- b0882;
    t931 <- (t930 `|` b1890);
    t932 <- (t931 `^` b4914);
    e.[19] <- t932;
    t935 <- a.[2];
    x937 <- (t935 `^` d762.[2]);
    ( _48,  _49, b0940) <- (ROL_64 x937 (W8.of_int 62));
    t943 <- a.[8];
    x945 <- (t943 `^` d762.[3]);
    ( _50,  _51, b1948) <- (ROL_64 x945 (W8.of_int 55));
    t951 <- a.[14];
    x953 <- (t951 `^` d762.[4]);
    ( _52,  _53, b2956) <- (ROL_64 x953 (W8.of_int 39));
    t959 <- a.[15];
    x961 <- (t959 `^` d762.[0]);
    ( _54,  _55, b3964) <- (ROL_64 x961 (W8.of_int 41));
    t967 <- a.[21];
    x969 <- (t967 `^` d762.[1]);
    ( _56,  _57, b4972) <- (ROL_64 x969 (W8.of_int 2));
    t973 <- b1948;
    t974 <- (invw t973);
    t975 <- (t974 `&` b2956);
    t976 <- (t975 `^` b0940);
    e.[20] <- t976;
    u977 <- b2956;
    u978 <- (u977 `|` b3964);
    t979 <- b1948;
    t980 <- (invw t979);
    t981 <- (t980 `^` u978);
    e.[21] <- t981;
    t982 <- b3964;
    t983 <- (t982 `&` b4972);
    t984 <- (t983 `^` b2956);
    e.[22] <- t984;
    t985 <- b0940;
    t986 <- (t985 `|` b4972);
    t987 <- (t986 `^` b3964);
    e.[23] <- t987;
    t988 <- b0940;
    t989 <- (t988 `&` b1948);
    t990 <- (t989 `^` b4972);
    e.[24] <- t990;
    return e;
  }
  proc __not_lane_basic (st:W64.t Array25.t, idx:int) : W64.t Array25.t = {
    var t:W64.t;
    t <- st.[idx];
    t <- (invw t);
    st.[idx] <- t;
    return st;
  }
  proc __complement_lanes_basic (st:W64.t Array25.t) : W64.t Array25.t = {
    
    st <@ __not_lane_basic (st, 1);
    st <@ __not_lane_basic (st, 2);
    st <@ __not_lane_basic (st, 8);
    st <@ __not_lane_basic (st, 12);
    st <@ __not_lane_basic (st, 17);
    st <@ __not_lane_basic (st, 20);
    return st;
  }
  proc __keccakf1600_basic (a:W64.t Array25.t) : W64.t Array25.t = {
    var s_e:W64.t Array25.t;
    var e:W64.t Array25.t;
    var rC:W64.t Array24.t;
    var rc:W64.t;
    var c:int;
    rC <- witness;
    e <- witness;
    s_e <- witness;
    a <@ __complement_lanes_basic (a);
    e <- s_e;
    c <- 0;
    (* Erased call to spill *)
    e <@ __pround_basic_inlined (e, a);
    (a, e) <- (swap_ e a);
    rC <- kECCAK1600_RC;
    rc <- rC.[c];
    e.[0] <- (e.[0] `^` rc);
    a <@ __pround_basic_inlined (a, e);
    (a, e) <- (swap_ e a);
    rC <- kECCAK1600_RC;
    rc <- rC.[(c + 1)];
    a.[0] <- (a.[0] `^` rc);
    (* Erased call to unspill *)
    c <- (c + 2);
    while ((c < (24 - 1))) {
      (* Erased call to spill *)
      e <@ __pround_basic_inlined (e, a);
      (a, e) <- (swap_ e a);
      rC <- kECCAK1600_RC;
      rc <- rC.[c];
      e.[0] <- (e.[0] `^` rc);
      a <@ __pround_basic_inlined (a, e);
      (a, e) <- (swap_ e a);
      rC <- kECCAK1600_RC;
      rc <- rC.[(c + 1)];
      a.[0] <- (a.[0] `^` rc);
      (* Erased call to unspill *)
      c <- (c + 2);
    }
    a <@ __complement_lanes_basic (a);
    return a;
  }
  proc _keccakf1600_basic (a:W64.t Array25.t) : W64.t Array25.t = {
    
    a <@ __keccakf1600_basic (a);
    return a;
  }
  proc keccakf1600_opt_loop_body (rax:W64.t, rbp:W64.t, rdi:W64.t, r13:W64.t,
                                  r10:W64.t, r11:W64.t, r8:W64.t, rsi:W64.t,
                                  r15:W64.t, rbx:W64.t, a:W64.t Array25.t,
                                  e:W64.t Array25.t) : W64.t * W64.t *
                                                       W64.t * W64.t *
                                                       W64.t * W64.t *
                                                       W64.t * W64.t *
                                                       W64.t * W64.t *
                                                       W64.t Array25.t *
                                                       W64.t Array25.t = {
    var cnt:W64.t;
    var rcx:W64.t;
    var rdx:W64.t;
    var r9:W64.t;
    var r12:W64.t;
    var r14:W64.t;
    var rC:W64.t Array24.t;
    rC <- witness;
    e.[0] <- r11;
    e.[1] <- rdi;
    cnt <- rax;
    e.[2] <- rsi;
    rcx <- a.[15];
    rcx <- (rcx `^` r8);
    rax <- rdi;
    rax <- (rax `^` a.[5]);
    rax <- (rax `^` rcx);
    rdx <- a.[16];
    rdx <- (rdx `^` rsi);
    rcx <- a.[11];
    rsi <- a.[6];
    rcx <- (rcx `^` rsi);
    rcx <- (rcx `^` rdx);
    rdx <- a.[17];
    rdx <- (rdx `^` r15);
    r9 <- r13;
    r9 <- (r9 `^` a.[7]);
    r9 <- (r9 `^` rdx);
    rdx <- r10;
    rdx <- (rdx `^` a.[23]);
    r12 <- a.[13];
    r12 <- (r12 `^` a.[8]);
    r12 <- (r12 `^` rdx);
    rdx <- r11;
    rdx <- (rdx `^` rbx);
    r14 <- a.[14];
    r14 <- (r14 `^` a.[9]);
    r14 <- (r14 `^` rdx);
    rax <- (rax `^` rbp);
    rcx <- (rcx `^` a.[1]);
    r9 <- (r9 `^` a.[2]);
    rdi <- a.[3];
    r12 <- (r12 `^` rdi);
    r14 <- (r14 `^` a.[4]);
    rdx <- (RORX_64 r12 (W8.of_int 63));
    rdx <- (rdx `^` rcx);
    e.[10] <- rdx;
    r11 <- (RORX_64 rcx (W8.of_int 63));
    r11 <- (r11 `^` r14);
    e.[9] <- r11;
    rcx <- (RORX_64 r14 (W8.of_int 63));
    rcx <- (rcx `^` r9);
    r9 <- (RORX_64 r9 (W8.of_int 63));
    r9 <- (r9 `^` rax);
    rax <- (RORX_64 rax (W8.of_int 63));
    rax <- (rax `^` r12);
    rbp <- (rbp `^` r11);
    rsi <- (rsi `^` r9);
    r11 <- r9;
    r9 <- (RORX_64 rsi (W8.of_int 20));
    r13 <- (r13 `^` rdx);
    r14 <- (RORX_64 r13 (W8.of_int 21));
    r10 <- (r10 `^` rcx);
    r10 <- (RORX_64 r10 (W8.of_int 43));
    rbx <- (rbx `^` rax);
    rbx <- (RORX_64 rbx (W8.of_int 50));
    rsi <- ((invw rbx) `&` rbp);
    rsi <- (rsi `^` r10);
    a.[6] <- rsi;
    rsi <- ((invw r14) `&` r10);
    r10 <- ((invw r10) `&` rbx);
    r10 <- (r10 `^` r14);
    e.[8] <- r10;
    r12 <- ((invw r9) `&` r14);
    rC <- kECCAK1600_RC;
    r14 <- cnt;
    r12 <- (r12 `^` rC.[(W64.to_uint r14)]);
    r12 <- (r12 `^` rbp);
    rsi <- (rsi `^` r9);
    e.[6] <- rsi;
    r9 <- ((invw rbp) `&` r9);
    r9 <- (r9 `^` rbx);
    e.[7] <- r9;
    rdi <- (rdi `^` rcx);
    rdx <- rcx;
    r9 <- (RORX_64 rdi (W8.of_int 36));
    rsi <- a.[9];
    rsi <- (rsi `^` rax);
    r10 <- (RORX_64 rsi (W8.of_int 44));
    rsi <- e.[1];
    r13 <- e.[9];
    rsi <- (rsi `^` r13);
    rsi <- (RORX_64 rsi (W8.of_int 61));
    rdi <- a.[16];
    rcx <- r11;
    rdi <- (rdi `^` r11);
    rdi <- (RORX_64 rdi (W8.of_int 19));
    rbp <- e.[10];
    r15 <- (r15 `^` rbp);
    rbx <- (RORX_64 r15 (W8.of_int 3));
    r15 <- ((invw rbx) `&` r9);
    r15 <- (r15 `^` rdi);
    e.[1] <- r15;
    r15 <- ((invw rsi) `&` rdi);
    rdi <- ((invw rdi) `&` rbx);
    rdi <- (rdi `^` rsi);
    e.[5] <- rdi;
    rsi <- ((invw r10) `&` rsi);
    rsi <- (rsi `^` r9);
    a.[16] <- rsi;
    r15 <- (r15 `^` r10);
    a.[3] <- r15;
    rsi <- ((invw r9) `&` r10);
    rsi <- (rsi `^` rbx);
    a.[9] <- rsi;
    rsi <- a.[1];
    rsi <- (rsi `^` r11);
    rsi <- (RORX_64 rsi (W8.of_int 63));
    rdi <- a.[7];
    rdi <- (rdi `^` rbp);
    rdi <- (RORX_64 rdi (W8.of_int 58));
    r9 <- a.[13];
    r9 <- (r9 `^` rdx);
    r9 <- (RORX_64 r9 (W8.of_int 39));
    r10 <- e.[0];
    r10 <- (r10 `^` rax);
    r10 <- (RORX_64 r10 (W8.of_int 56));
    r14 <- r13;
    r8 <- (r8 `^` r13);
    r8 <- (RORX_64 r8 (W8.of_int 46));
    r11 <- ((invw r8) `&` rsi);
    r11 <- (r11 `^` r10);
    a.[13] <- r11;
    r11 <- ((invw r9) `&` r10);
    r13 <- ((invw r10) `&` r8);
    r13 <- (r13 `^` r9);
    r9 <- ((invw rdi) `&` r9);
    r9 <- (r9 `^` rsi);
    a.[7] <- r9;
    r11 <- (r11 `^` rdi);
    e.[4] <- r11;
    rsi <- ((invw rsi) `&` rdi);
    rsi <- (rsi `^` r8);
    e.[0] <- rsi;
    rsi <- a.[4];
    rsi <- (rsi `^` rax);
    rsi <- (RORX_64 rsi (W8.of_int 37));
    rdi <- a.[5];
    rdi <- (rdi `^` r14);
    rdi <- (RORX_64 rdi (W8.of_int 28));
    r8 <- a.[11];
    r8 <- (r8 `^` rcx);
    r8 <- (RORX_64 r8 (W8.of_int 54));
    r9 <- a.[17];
    r9 <- (r9 `^` rbp);
    r11 <- (RORX_64 r9 (W8.of_int 49));
    r9 <- a.[23];
    r9 <- (r9 `^` rdx);
    rbx <- (RORX_64 r9 (W8.of_int 8));
    r10 <- ((invw rbx) `&` rsi);
    r10 <- (r10 `^` r11);
    r15 <- ((invw r8) `&` r11);
    r11 <- ((invw r11) `&` rbx);
    r11 <- (r11 `^` r8);
    a.[17] <- r11;
    r8 <- ((invw rdi) `&` r8);
    r8 <- (r8 `^` rsi);
    a.[23] <- r8;
    r15 <- (r15 `^` rdi);
    a.[5] <- r15;
    rsi <- ((invw rsi) `&` rdi);
    rsi <- (rsi `^` rbx);
    a.[11] <- rsi;
    rsi <- rbp;
    rsi <- (rsi `^` a.[2]);
    rdx <- (rdx `^` a.[8]);
    rax <- (rax `^` a.[14]);
    rdi <- r14;
    rdi <- (rdi `^` a.[15]);
    rcx <- (rcx `^` e.[2]);
    rsi <- (RORX_64 rsi (W8.of_int 2));
    rdx <- (RORX_64 rdx (W8.of_int 9));
    rax <- (RORX_64 rax (W8.of_int 25));
    rdi <- (RORX_64 rdi (W8.of_int 23));
    rcx <- (RORX_64 rcx (W8.of_int 62));
    r9 <- ((invw rcx) `&` rsi);
    r9 <- (r9 `^` rdi);
    a.[15] <- r9;
    r14 <- ((invw rax) `&` rdi);
    r11 <- ((invw rdi) `&` rcx);
    r11 <- (r11 `^` rax);
    rax <- ((invw rdx) `&` rax);
    rax <- (rax `^` rsi);
    rbp <- rax;
    a.[14] <- rax;
    r14 <- (r14 `^` rdx);
    e.[2] <- r14;
    rdi <- ((invw rsi) `&` rdx);
    rdi <- (rdi `^` rcx);
    rax <- r8;
    rax <- (rax `^` a.[7]);
    rsi <- a.[16];
    rsi <- (rsi `^` rbp);
    rsi <- (rsi `^` rax);
    rbp <- a.[3];
    rax <- rbp;
    rax <- (rax `^` e.[6]);
    rdx <- r15;
    rdx <- (rdx `^` e.[4]);
    rdx <- (rdx `^` rax);
    rax <- e.[5];
    rax <- (rax `^` a.[17]);
    r8 <- r11;
    r8 <- (r8 `^` e.[8]);
    r8 <- (r8 `^` rax);
    rbx <- a.[13];
    rbx <- (rbx `^` e.[1]);
    rcx <- r9;
    rcx <- (rcx `^` a.[6]);
    rcx <- (rcx `^` rbx);
    rbx <- e.[7];
    rbx <- (rbx `^` rdi);
    rax <- e.[0];
    rax <- (rax `^` a.[9]);
    rax <- (rax `^` rbx);
    rsi <- (rsi `^` r12);
    rdx <- (rdx `^` r14);
    r8 <- (r8 `^` r13);
    rcx <- (rcx `^` r10);
    r14 <- a.[11];
    rax <- (rax `^` r14);
    r15 <- (RORX_64 rcx (W8.of_int 63));
    r15 <- (r15 `^` rdx);
    rbx <- (RORX_64 rdx (W8.of_int 63));
    rbx <- (rbx `^` rax);
    r9 <- (RORX_64 rax (W8.of_int 63));
    r9 <- (r9 `^` r8);
    r8 <- (RORX_64 r8 (W8.of_int 63));
    r8 <- (r8 `^` rsi);
    rdx <- (RORX_64 rsi (W8.of_int 63));
    rdx <- (rdx `^` rcx);
    r12 <- (r12 `^` rbx);
    rbp <- (rbp `^` r8);
    rax <- (RORX_64 rbp (W8.of_int 20));
    r13 <- (r13 `^` r15);
    rcx <- (RORX_64 r13 (W8.of_int 21));
    r10 <- (r10 `^` r9);
    rsi <- (RORX_64 r10 (W8.of_int 43));
    rdi <- (rdi `^` rdx);
    rdi <- (RORX_64 rdi (W8.of_int 50));
    r10 <- ((invw rdi) `&` r12);
    r10 <- (r10 `^` rsi);
    a.[3] <- r10;
    r10 <- ((invw rcx) `&` rsi);
    rsi <- ((invw rsi) `&` rdi);
    rsi <- (rsi `^` rcx);
    a.[2] <- rsi;
    rbp <- ((invw rax) `&` rcx);
    rcx <- cnt;
    rC <- kECCAK1600_RC;
    rbp <- (rbp `^` rC.[(W64.to_uint (rcx + (W64.of_int 1)))]);
    rbp <- (rbp `^` r12);
    e.[9] <- rbp;
    r10 <- (r10 `^` rax);
    a.[1] <- r10;
    rax <- ((invw r12) `&` rax);
    rax <- (rax `^` rdi);
    a.[4] <- rax;
    rax <- a.[6];
    rax <- (rax `^` r9);
    rax <- (RORX_64 rax (W8.of_int 36));
    rcx <- a.[9];
    rcx <- (rcx `^` rdx);
    rcx <- (RORX_64 rcx (W8.of_int 44));
    rsi <- a.[7];
    rsi <- (rsi `^` rbx);
    rsi <- (RORX_64 rsi (W8.of_int 61));
    rdi <- a.[5];
    rdi <- (rdi `^` r8);
    rdi <- (RORX_64 rdi (W8.of_int 19));
    r11 <- (r11 `^` r15);
    r10 <- (RORX_64 r11 (W8.of_int 3));
    r11 <- ((invw r10) `&` rax);
    r11 <- (r11 `^` rdi);
    a.[8] <- r11;
    r11 <- ((invw rsi) `&` rdi);
    rdi <- ((invw rdi) `&` r10);
    rdi <- (rdi `^` rsi);
    a.[7] <- rdi;
    rsi <- ((invw rcx) `&` rsi);
    rsi <- (rsi `^` rax);
    a.[5] <- rsi;
    r11 <- (r11 `^` rcx);
    a.[6] <- r11;
    rax <- ((invw rax) `&` rcx);
    rax <- (rax `^` r10);
    a.[9] <- rax;
    rax <- e.[6];
    rax <- (rax `^` r8);
    rax <- (RORX_64 rax (W8.of_int 63));
    rcx <- e.[5];
    rcx <- (rcx `^` r15);
    rcx <- (RORX_64 rcx (W8.of_int 58));
    rsi <- a.[13];
    rsi <- (rsi `^` r9);
    rsi <- (RORX_64 rsi (W8.of_int 39));
    rdi <- r14;
    rdi <- (rdi `^` rdx);
    rdi <- (RORX_64 rdi (W8.of_int 56));
    r10 <- a.[14];
    r10 <- (r10 `^` rbx);
    r10 <- (RORX_64 r10 (W8.of_int 46));
    r11 <- ((invw r10) `&` rax);
    r11 <- (r11 `^` rdi);
    a.[13] <- r11;
    r11 <- ((invw rsi) `&` rdi);
    r13 <- ((invw rdi) `&` r10);
    r13 <- (r13 `^` rsi);
    rdi <- ((invw rcx) `&` rsi);
    rdi <- (rdi `^` rax);
    r11 <- (r11 `^` rcx);
    a.[11] <- r11;
    rax <- ((invw rax) `&` rcx);
    rax <- (rax `^` r10);
    a.[14] <- rax;
    rax <- e.[7];
    rax <- (rax `^` rdx);
    rax <- (RORX_64 rax (W8.of_int 37));
    rcx <- a.[16];
    rcx <- (rcx `^` rbx);
    rcx <- (RORX_64 rcx (W8.of_int 28));
    rsi <- e.[4];
    rsi <- (rsi `^` r8);
    r11 <- (RORX_64 rsi (W8.of_int 54));
    rsi <- a.[17];
    rsi <- (rsi `^` r15);
    r14 <- (RORX_64 rsi (W8.of_int 49));
    rsi <- a.[15];
    rsi <- (rsi `^` r9);
    r12 <- (RORX_64 rsi (W8.of_int 8));
    r10 <- ((invw r12) `&` rax);
    r10 <- (r10 `^` r14);
    rsi <- ((invw r11) `&` r14);
    r14 <- ((invw r14) `&` r12);
    r14 <- (r14 `^` r11);
    a.[17] <- r14;
    r11 <- ((invw rcx) `&` r11);
    r11 <- (r11 `^` rax);
    a.[15] <- r11;
    rsi <- (rsi `^` rcx);
    a.[16] <- rsi;
    r11 <- ((invw rax) `&` rcx);
    r11 <- (r11 `^` r12);
    r15 <- (r15 `^` e.[8]);
    r9 <- (r9 `^` e.[1]);
    rdx <- (rdx `^` e.[0]);
    rbx <- (rbx `^` a.[23]);
    r8 <- (r8 `^` e.[2]);
    rax <- (RORX_64 r15 (W8.of_int 2));
    rcx <- (RORX_64 r9 (W8.of_int 9));
    rdx <- (RORX_64 rdx (W8.of_int 25));
    r9 <- (RORX_64 rbx (W8.of_int 23));
    r14 <- (RORX_64 r8 (W8.of_int 62));
    r8 <- ((invw r14) `&` rax);
    r8 <- (r8 `^` r9);
    a.[23] <- r8;
    rsi <- ((invw rdx) `&` r9);
    r15 <- ((invw r9) `&` r14);
    r15 <- (r15 `^` rdx);
    r8 <- ((invw rcx) `&` rdx);
    r8 <- (r8 `^` rax);
    rsi <- (rsi `^` rcx);
    rbx <- ((invw rax) `&` rcx);
    rbx <- (rbx `^` r14);
    rcx <- cnt;
    rcx <- (rcx + (W64.of_int 2));
    rax <- rcx;
    rbp <- e.[9];
    return (rax, rbp, rdi, r13, r10, r11, r8, rsi, r15, rbx, a, e);
  }
  proc read_regs_opt (a:W64.t Array25.t) : W64.t * W64.t * W64.t * W64.t *
                                           W64.t * W64.t * W64.t * W64.t *
                                           W64.t = {
    var rbp:W64.t;
    var rdi:W64.t;
    var r13:W64.t;
    var r10:W64.t;
    var r11:W64.t;
    var r8:W64.t;
    var rsi:W64.t;
    var r15:W64.t;
    var rbx:W64.t;
    rbp <- a.[0];
    rdi <- a.[10];
    r13 <- a.[12];
    r10 <- a.[18];
    r11 <- a.[19];
    r8 <- a.[20];
    rsi <- a.[21];
    r15 <- a.[22];
    rbx <- a.[24];
    return (rbp, rdi, r13, r10, r11, r8, rsi, r15, rbx);
  }
  proc store_regs_opt (a:W64.t Array25.t, rbp:W64.t, rdi:W64.t, r13:W64.t,
                       r10:W64.t, r11:W64.t, r8:W64.t, rsi:W64.t, r15:W64.t,
                       rbx:W64.t) : W64.t Array25.t = {
    
    a.[0] <- rbp;
    a.[10] <- rdi;
    a.[12] <- r13;
    a.[18] <- r10;
    a.[19] <- r11;
    a.[20] <- r8;
    a.[21] <- rsi;
    a.[22] <- r15;
    a.[24] <- rbx;
    return a;
  }
  proc __keccakf1600_opt (a:W64.t Array25.t) : W64.t Array25.t = {
    var rbp:W64.t;
    var rdi:W64.t;
    var r13:W64.t;
    var r10:W64.t;
    var r11:W64.t;
    var r8:W64.t;
    var rsi:W64.t;
    var r15:W64.t;
    var rbx:W64.t;
    var rax:W64.t;
    var e:W64.t Array25.t;
    e <- witness;
    (rbp, rdi, r13, r10, r11, r8, rsi, r15, rbx) <@ read_regs_opt (a);
    rax <- (W64.of_int 0);
    (rax, rbp, rdi, r13, r10, r11, r8, rsi, r15, rbx, a, e) <@ keccakf1600_opt_loop_body (
    rax, rbp, rdi, r13, r10, r11, r8, rsi, r15, rbx, a, e);
    while ((rax \ult (W64.of_int 24))) {
      (rax, rbp, rdi, r13, r10, r11, r8, rsi, r15, rbx, a, e) <@ keccakf1600_opt_loop_body (
      rax, rbp, rdi, r13, r10, r11, r8, rsi, r15, rbx, a, e);
    }
    a <@ store_regs_opt (a, rbp, rdi, r13, r10, r11, r8, rsi, r15, rbx);
    return a;
  }
  proc _keccakf1600_opt (a:W64.t Array25.t) : W64.t Array25.t = {
    
    a <@ __keccakf1600_opt (a);
    return a;
  }
  proc __keccakf1600_pround_avx2 (state:W256.t Array7.t) : W256.t Array7.t = {
    var c00:W256.t;
    var c14:W256.t;
    var t2:W256.t;
    var t4:W256.t;
    var t0:W256.t;
    var t1:W256.t;
    var d14:W256.t;
    var d00:W256.t;
    var t3:W256.t;
    var t5:W256.t;
    var t6:W256.t;
    var t7:W256.t;
    var t8:W256.t;
    c00 <-
    (VPSHUFD_256 state.[2]
    (W8.of_int
    ((2 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((3 %% (2 ^ 2)) + ((2 ^ 2) * ((0 %% (2 ^ 2)) + ((2 ^ 2) * 1))))))));
    c14 <- (state.[5] `^` state.[3]);
    t2 <- (state.[4] `^` state.[6]);
    c14 <- (c14 `^` state.[1]);
    c14 <- (c14 `^` t2);
    t4 <-
    (VPERMQ c14
    (W8.of_int
    ((3 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((0 %% (2 ^ 2)) + ((2 ^ 2) * ((1 %% (2 ^ 2)) + ((2 ^ 2) * 2))))))));
    c00 <- (c00 `^` state.[2]);
    t0 <-
    (VPERMQ c00
    (W8.of_int
    ((2 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((3 %% (2 ^ 2)) + ((2 ^ 2) * ((0 %% (2 ^ 2)) + ((2 ^ 2) * 1))))))));
    t1 <- (c14 \vshr64u256 (W128.of_int 63));
    t2 <- (c14 \vadd64u256 c14);
    t1 <- (t1 `|` t2);
    d14 <-
    (VPERMQ t1
    (W8.of_int
    ((1 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((2 %% (2 ^ 2)) + ((2 ^ 2) * ((3 %% (2 ^ 2)) + ((2 ^ 2) * 0))))))));
    d00 <- (t1 `^` t4);
    d00 <-
    (VPERMQ d00
    (W8.of_int
    ((0 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((0 %% (2 ^ 2)) + ((2 ^ 2) * ((0 %% (2 ^ 2)) + ((2 ^ 2) * 0))))))));
    c00 <- (c00 `^` state.[0]);
    c00 <- (c00 `^` t0);
    t0 <- (c00 \vshr64u256 (W128.of_int 63));
    t1 <- (c00 \vadd64u256 c00);
    t1 <- (t1 `|` t0);
    state.[2] <- (state.[2] `^` d00);
    state.[0] <- (state.[0] `^` d00);
    d14 <-
    (VPBLEND_8u32 d14 t1
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    t4 <-
    (VPBLEND_8u32 t4 c00
    (W8.of_int
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((0 %% (2 ^ 1)) + ((2 ^ 1) * 0))))))))))))))
    ));
    d14 <- (d14 `^` t4);
    t3 <- (VPSLLV_4u64 state.[2] kECCAK_RHOTATES_LEFT.[0]);
    state.[2] <- (VPSRLV_4u64 state.[2] kECCAK_RHOTATES_RIGHT.[0]);
    state.[2] <- (state.[2] `|` t3);
    state.[3] <- (state.[3] `^` d14);
    t4 <- (VPSLLV_4u64 state.[3] kECCAK_RHOTATES_LEFT.[2]);
    state.[3] <- (VPSRLV_4u64 state.[3] kECCAK_RHOTATES_RIGHT.[2]);
    state.[3] <- (state.[3] `|` t4);
    state.[4] <- (state.[4] `^` d14);
    t5 <- (VPSLLV_4u64 state.[4] kECCAK_RHOTATES_LEFT.[3]);
    state.[4] <- (VPSRLV_4u64 state.[4] kECCAK_RHOTATES_RIGHT.[3]);
    state.[4] <- (state.[4] `|` t5);
    state.[5] <- (state.[5] `^` d14);
    t6 <- (VPSLLV_4u64 state.[5] kECCAK_RHOTATES_LEFT.[4]);
    state.[5] <- (VPSRLV_4u64 state.[5] kECCAK_RHOTATES_RIGHT.[4]);
    state.[5] <- (state.[5] `|` t6);
    state.[6] <- (state.[6] `^` d14);
    t3 <-
    (VPERMQ state.[2]
    (W8.of_int
    ((1 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((3 %% (2 ^ 2)) + ((2 ^ 2) * ((0 %% (2 ^ 2)) + ((2 ^ 2) * 2))))))));
    t4 <-
    (VPERMQ state.[3]
    (W8.of_int
    ((1 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((3 %% (2 ^ 2)) + ((2 ^ 2) * ((0 %% (2 ^ 2)) + ((2 ^ 2) * 2))))))));
    t7 <- (VPSLLV_4u64 state.[6] kECCAK_RHOTATES_LEFT.[5]);
    t1 <- (VPSRLV_4u64 state.[6] kECCAK_RHOTATES_RIGHT.[5]);
    t1 <- (t1 `|` t7);
    state.[1] <- (state.[1] `^` d14);
    t5 <-
    (VPERMQ state.[4]
    (W8.of_int
    ((3 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((2 %% (2 ^ 2)) + ((2 ^ 2) * ((1 %% (2 ^ 2)) + ((2 ^ 2) * 0))))))));
    t6 <-
    (VPERMQ state.[5]
    (W8.of_int
    ((2 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((0 %% (2 ^ 2)) + ((2 ^ 2) * ((3 %% (2 ^ 2)) + ((2 ^ 2) * 1))))))));
    t8 <- (VPSLLV_4u64 state.[1] kECCAK_RHOTATES_LEFT.[1]);
    t2 <- (VPSRLV_4u64 state.[1] kECCAK_RHOTATES_RIGHT.[1]);
    t2 <- (t2 `|` t8);
    t7 <- (VPSRLDQ_256 t1 (W8.of_int 8));
    t0 <- ((invw t1) `&` t7);
    state.[3] <-
    (VPBLEND_8u32 t2 t6
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((0 %% (2 ^ 1)) + ((2 ^ 1) * 0))))))))))))))
    ));
    t8 <-
    (VPBLEND_8u32 t4 t2
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((0 %% (2 ^ 1)) + ((2 ^ 1) * 0))))))))))))))
    ));
    state.[5] <-
    (VPBLEND_8u32 t3 t4
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((0 %% (2 ^ 1)) + ((2 ^ 1) * 0))))))))))))))
    ));
    t7 <-
    (VPBLEND_8u32 t2 t3
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((0 %% (2 ^ 1)) + ((2 ^ 1) * 0))))))))))))))
    ));
    state.[3] <-
    (VPBLEND_8u32 state.[3] t4
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((0 %% (2 ^ 1)) + ((2 ^ 1) * 0))))))))))))))
    ));
    t8 <-
    (VPBLEND_8u32 t8 t5
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((0 %% (2 ^ 1)) + ((2 ^ 1) * 0))))))))))))))
    ));
    state.[5] <-
    (VPBLEND_8u32 state.[5] t2
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((0 %% (2 ^ 1)) + ((2 ^ 1) * 0))))))))))))))
    ));
    t7 <-
    (VPBLEND_8u32 t7 t6
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((0 %% (2 ^ 1)) + ((2 ^ 1) * 0))))))))))))))
    ));
    state.[3] <-
    (VPBLEND_8u32 state.[3] t5
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    t8 <-
    (VPBLEND_8u32 t8 t6
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    state.[5] <-
    (VPBLEND_8u32 state.[5] t6
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    t7 <-
    (VPBLEND_8u32 t7 t4
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    state.[3] <- ((invw state.[3]) `&` t8);
    state.[5] <- ((invw state.[5]) `&` t7);
    state.[6] <-
    (VPBLEND_8u32 t5 t2
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((0 %% (2 ^ 1)) + ((2 ^ 1) * 0))))))))))))))
    ));
    t8 <-
    (VPBLEND_8u32 t3 t5
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((0 %% (2 ^ 1)) + ((2 ^ 1) * 0))))))))))))))
    ));
    state.[3] <- (state.[3] `^` t3);
    state.[6] <-
    (VPBLEND_8u32 state.[6] t3
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((0 %% (2 ^ 1)) + ((2 ^ 1) * 0))))))))))))))
    ));
    t8 <-
    (VPBLEND_8u32 t8 t4
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((0 %% (2 ^ 1)) + ((2 ^ 1) * 0))))))))))))))
    ));
    state.[5] <- (state.[5] `^` t5);
    state.[6] <-
    (VPBLEND_8u32 state.[6] t4
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    t8 <-
    (VPBLEND_8u32 t8 t2
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    state.[6] <- ((invw state.[6]) `&` t8);
    state.[6] <- (state.[6] `^` t6);
    state.[4] <-
    (VPERMQ t1
    (W8.of_int
    ((2 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((3 %% (2 ^ 2)) + ((2 ^ 2) * ((1 %% (2 ^ 2)) + ((2 ^ 2) * 0))))))));
    t8 <-
    (VPBLEND_8u32 state.[4] state.[0]
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((0 %% (2 ^ 1)) + ((2 ^ 1) * 0))))))))))))))
    ));
    state.[1] <-
    (VPERMQ t1
    (W8.of_int
    ((1 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((2 %% (2 ^ 2)) + ((2 ^ 2) * ((3 %% (2 ^ 2)) + ((2 ^ 2) * 0))))))));
    state.[1] <-
    (VPBLEND_8u32 state.[1] state.[0]
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    state.[1] <- ((invw state.[1]) `&` t8);
    state.[2] <-
    (VPBLEND_8u32 t4 t5
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((0 %% (2 ^ 1)) + ((2 ^ 1) * 0))))))))))))))
    ));
    t7 <-
    (VPBLEND_8u32 t6 t4
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((0 %% (2 ^ 1)) + ((2 ^ 1) * 0))))))))))))))
    ));
    state.[2] <-
    (VPBLEND_8u32 state.[2] t6
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((0 %% (2 ^ 1)) + ((2 ^ 1) * 0))))))))))))))
    ));
    t7 <-
    (VPBLEND_8u32 t7 t3
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((0 %% (2 ^ 1)) + ((2 ^ 1) * 0))))))))))))))
    ));
    state.[2] <-
    (VPBLEND_8u32 state.[2] t3
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    t7 <-
    (VPBLEND_8u32 t7 t5
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    state.[2] <- ((invw state.[2]) `&` t7);
    state.[2] <- (state.[2] `^` t2);
    t0 <-
    (VPERMQ t0
    (W8.of_int
    ((0 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((0 %% (2 ^ 2)) + ((2 ^ 2) * ((0 %% (2 ^ 2)) + ((2 ^ 2) * 0))))))));
    state.[3] <-
    (VPERMQ state.[3]
    (W8.of_int
    ((3 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((2 %% (2 ^ 2)) + ((2 ^ 2) * ((1 %% (2 ^ 2)) + ((2 ^ 2) * 0))))))));
    state.[5] <-
    (VPERMQ state.[5]
    (W8.of_int
    ((1 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((3 %% (2 ^ 2)) + ((2 ^ 2) * ((0 %% (2 ^ 2)) + ((2 ^ 2) * 2))))))));
    state.[6] <-
    (VPERMQ state.[6]
    (W8.of_int
    ((2 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((0 %% (2 ^ 2)) + ((2 ^ 2) * ((3 %% (2 ^ 2)) + ((2 ^ 2) * 1))))))));
    state.[4] <-
    (VPBLEND_8u32 t6 t3
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((0 %% (2 ^ 1)) + ((2 ^ 1) * 0))))))))))))))
    ));
    t7 <-
    (VPBLEND_8u32 t5 t6
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((0 %% (2 ^ 1)) + ((2 ^ 1) * 0))))))))))))))
    ));
    state.[4] <-
    (VPBLEND_8u32 state.[4] t5
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((0 %% (2 ^ 1)) + ((2 ^ 1) * 0))))))))))))))
    ));
    t7 <-
    (VPBLEND_8u32 t7 t2
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((0 %% (2 ^ 1)) + ((2 ^ 1) * 0))))))))))))))
    ));
    state.[4] <-
    (VPBLEND_8u32 state.[4] t2
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    t7 <-
    (VPBLEND_8u32 t7 t3
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    state.[4] <- ((invw state.[4]) `&` t7);
    state.[0] <- (state.[0] `^` t0);
    state.[1] <- (state.[1] `^` t1);
    state.[4] <- (state.[4] `^` t4);
    return state;
  }
  proc __keccakf1600_avx2 (state:W256.t Array7.t) : W256.t Array7.t = {
    var round_constants:W64.t Array24.t;
    var rc:W256.t;
    var r:int;
    round_constants <- witness;
    round_constants <- kECCAK1600_RC;
    r <- 0;
    state <@ __keccakf1600_pround_avx2 (state);
    rc <- (VPBROADCAST_4u64 round_constants.[r]);
    state.[0] <- (state.[0] `^` rc);
    r <- (r + 1);
    while ((r < 24)) {
      state <@ __keccakf1600_pround_avx2 (state);
      rc <- (VPBROADCAST_4u64 round_constants.[r]);
      state.[0] <- (state.[0] `^` rc);
      r <- (r + 1);
    }
    return state;
  }
  proc _keccakf1600_avx2 (state:W256.t Array7.t) : W256.t Array7.t = {
    
    state <@ __keccakf1600_avx2 (state);
    return state;
  }
  proc __stavx2_pack (st:W64.t Array25.t) : W256.t Array7.t = {
    var state:W256.t Array7.t;
    var t128_1:W128.t;
    var t128_0:W128.t;
    var r:W64.t;
    var t256_0:W256.t;
    var t256_1:W256.t;
    var t256_2:W256.t;
    state <- witness;
    state.[0] <-
    (VPBROADCAST_4u64
    (get64_direct (WArray200.init64 (fun i => st.[i])) (8 * 0)));
    state.[1] <-
    (get256_direct (WArray200.init64 (fun i => st.[i])) (1 * 8));
    t128_1 <- (VMOV_64 st.[5]);
    state.[3] <-
    (get256_direct (WArray200.init64 (fun i => st.[i])) (6 * 8));
    t128_0 <- (VMOV_64 st.[10]);
    state.[4] <-
    (get256_direct (WArray200.init64 (fun i => st.[i])) (11 * 8));
    r <- st.[15];
    t128_1 <- (VPINSR_2u64 t128_1 r (W8.of_int 1));
    state.[5] <-
    (get256_direct (WArray200.init64 (fun i => st.[i])) (16 * 8));
    r <- st.[20];
    t128_0 <- (VPINSR_2u64 t128_0 r (W8.of_int 1));
    t256_0 <- (zeroextu256 t128_0);
    t256_0 <- (VINSERTI128 t256_0 t128_1 (W8.of_int 1));
    state.[2] <- t256_0;
    state.[6] <-
    (get256_direct (WArray200.init64 (fun i => st.[i])) (21 * 8));
    t256_0 <-
    (VPBLEND_8u32 state.[3] state.[5]
    (W8.of_int
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    t256_1 <-
    (VPBLEND_8u32 state.[6] state.[4]
    (W8.of_int
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    t256_2 <-
    (VPBLEND_8u32 state.[4] state.[3]
    (W8.of_int
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    state.[3] <-
    (VPBLEND_8u32 t256_0 t256_1
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    state.[4] <-
    (VPBLEND_8u32 t256_1 t256_0
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    t256_0 <-
    (VPBLEND_8u32 state.[5] state.[6]
    (W8.of_int
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    state.[5] <-
    (VPBLEND_8u32 t256_0 t256_2
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    state.[6] <-
    (VPBLEND_8u32 t256_2 t256_0
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    return state;
  }
  proc __stavx2_unpack (st:W64.t Array25.t, state:W256.t Array7.t) : 
  W64.t Array25.t = {
    var t256_0:W256.t;
    var t256_1:W256.t;
    var t256_2:W256.t;
    var t256_3:W256.t;
    var t256_4:W256.t;
    st <-
    (Array25.init
    (WArray200.get64
    (WArray200.set128_direct (WArray200.init64 (fun i => st.[i])) (0 * 8)
    (truncateu128 state.[0]))));
    st <-
    (Array25.init
    (WArray200.get64
    (WArray200.set256_direct (WArray200.init64 (fun i => st.[i])) (3 * 8)
    state.[2])));
    st <-
    (Array25.init
    (WArray200.get64
    (WArray200.set256_direct (WArray200.init64 (fun i => st.[i])) (1 * 8)
    state.[1])));
    t256_0 <-
    (VPBLEND_8u32 state.[3] state.[4]
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    t256_1 <-
    (VPBLEND_8u32 state.[4] state.[3]
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    t256_2 <-
    (VPBLEND_8u32 state.[5] state.[6]
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    t256_3 <-
    (VPBLEND_8u32 state.[6] state.[5]
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    t256_4 <-
    (VPBLEND_8u32 t256_0 t256_3
    (W8.of_int
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    st <-
    (Array25.init
    (WArray200.get64
    (WArray200.set256_direct (WArray200.init64 (fun i => st.[i])) (6 * 8)
    t256_4)));
    st <-
    (Array25.init
    (WArray200.get64
    (WArray200.set128_direct (WArray200.init64 (fun i => st.[i])) (10 * 8)
    (truncateu128 state.[2]))));
    st <-
    (Array25.init
    (WArray200.get64
    (WArray200.set256_direct (WArray200.init64 (fun i => st.[i])) (12 * 8)
    state.[2])));
    t256_4 <-
    (VPBLEND_8u32 t256_3 t256_1
    (W8.of_int
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    st <-
    (Array25.init
    (WArray200.get64
    (WArray200.set256_direct (WArray200.init64 (fun i => st.[i])) (11 * 8)
    t256_4)));
    st <-
    (Array25.init
    (WArray200.get64
    (WArray200.set128_direct (WArray200.init64 (fun i => st.[i])) (19 * 8)
    (truncateu128 state.[2]))));
    t256_4 <-
    (VPBLEND_8u32 t256_2 t256_0
    (W8.of_int
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    st <-
    (Array25.init
    (WArray200.get64
    (WArray200.set256_direct (WArray200.init64 (fun i => st.[i])) (16 * 8)
    t256_4)));
    t256_4 <-
    (VPBLEND_8u32 t256_1 t256_2
    (W8.of_int
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    st <-
    (Array25.init
    (WArray200.get64
    (WArray200.set256_direct (WArray200.init64 (fun i => st.[i])) (21 * 8)
    t256_4)));
    return st;
  }
  proc _keccakf1600_st25_avx2 (st25:W64.t Array25.t) : W64.t Array25.t = {
    var state:W256.t Array7.t;
    state <- witness;
    state <@ __stavx2_pack (st25);
    state <@ __keccakf1600_avx2 (state);
    st25 <@ __stavx2_unpack (st25, state);
    return st25;
  }
  proc _keccakf1600 (a:W64.t Array25.t) : W64.t Array25.t = {
    var kECCAK_F:int;
    kECCAK_F <@ __KECCAK_F ((2 + 512));
    if ((kECCAK_F = 2)) {
      a <@ _keccakf1600_opt (a);
    } else {
      if ((kECCAK_F = 1)) {
        a <@ _keccakf1600_basic (a);
      } else {
        if ((kECCAK_F = 3)) {
          a <@ _keccakf1600_st25_avx2 (a);
        } else {
          a <@ _keccakf1600_ref (a);
        }
      }
    }
    return a;
  }
  proc __state_init (st:W64.t Array25.t) : W64.t Array25.t = {
    var hAS_AVX2:bool;
    var z64:W64.t;
    var z256:W256.t;
    var i:int;
    hAS_AVX2 <@ __HAS_FEATURE (4, ((1 + 2) + 4));
    if (hAS_AVX2) {
      z256 <- (set0_256);
      st <-
      (Array25.init
      (WArray200.get64
      (WArray200.set256 (WArray200.init64 (fun i_0 => st.[i_0])) 0 z256)));
      st <-
      (Array25.init
      (WArray200.get64
      (WArray200.set256 (WArray200.init64 (fun i_0 => st.[i_0])) 1 z256)));
      st <-
      (Array25.init
      (WArray200.get64
      (WArray200.set256 (WArray200.init64 (fun i_0 => st.[i_0])) 2 z256)));
      st <-
      (Array25.init
      (WArray200.get64
      (WArray200.set256 (WArray200.init64 (fun i_0 => st.[i_0])) 3 z256)));
      st <-
      (Array25.init
      (WArray200.get64
      (WArray200.set256 (WArray200.init64 (fun i_0 => st.[i_0])) 4 z256)));
      st <-
      (Array25.init
      (WArray200.get64
      (WArray200.set256 (WArray200.init64 (fun i_0 => st.[i_0])) 5 z256)));
      st.[24] <- (W64.of_int 0);
    } else {
      z64 <- (W64.of_int 0);
      i <- 0;
      while ((i < 25)) {
        st.[i] <- z64;
        i <- (i + 1);
      }
    }
    return st;
  }
  proc __u64_to_u256 (x:W64.t, l:int) : W256.t = {
    var t256:W256.t;
    var t128:W128.t;
    if (((l %% 2) = 0)) {
      t128 <- (VMOV_64 x);
    } else {
      t128 <- (set0_128);
      t128 <- (VPINSR_2u64 t128 x (W8.of_int 1));
    }
    t256 <- (set0_256);
    if (((l %/ 2) = 0)) {
      t256 <- (VINSERTI128 t256 t128 (W8.of_int 0));
    } else {
      t256 <- (VINSERTI128 t256 t128 (W8.of_int 1));
    }
    return t256;
  }
  proc __state_init_avx2 () : W256.t Array7.t = {
    var st:W256.t Array7.t;
    var i:int;
    st <- witness;
    i <- 0;
    while ((i < 7)) {
      st.[i] <- (set0_256);
      i <- (i + 1);
    }
    return st;
  }
  proc __perm_reg3456_avx2 (r3:W256.t, r4:W256.t, r5:W256.t, r6:W256.t) : 
  W256.t * W256.t * W256.t * W256.t = {
    var st3:W256.t;
    var st4:W256.t;
    var st5:W256.t;
    var st6:W256.t;
    var t256_0:W256.t;
    var t256_1:W256.t;
    var t256_2:W256.t;
    t256_0 <-
    (VPBLEND_8u32 r3 r5
    (W8.of_int
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    t256_1 <-
    (VPBLEND_8u32 r6 r4
    (W8.of_int
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    t256_2 <-
    (VPBLEND_8u32 r4 r3
    (W8.of_int
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    st3 <-
    (VPBLEND_8u32 t256_0 t256_1
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    st4 <-
    (VPBLEND_8u32 t256_1 t256_0
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    t256_0 <-
    (VPBLEND_8u32 r5 r6
    (W8.of_int
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    st5 <-
    (VPBLEND_8u32 t256_0 t256_2
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    st6 <-
    (VPBLEND_8u32 t256_2 t256_0
    (W8.of_int
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((0 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) +
    ((2 ^ 1) *
    ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
    ));
    return (st3, st4, st5, st6);
  }
  proc __addstate_r3456_avx2 (st:W256.t Array7.t, r3:W256.t, r4:W256.t,
                              r5:W256.t, r6:W256.t) : W256.t Array7.t = {
    
    (r3, r4, r5, r6) <@ __perm_reg3456_avx2 (r3, r4, r5, r6);
    st.[3] <- (st.[3] `^` r3);
    st.[4] <- (st.[4] `^` r4);
    st.[5] <- (st.[5] `^` r5);
    st.[6] <- (st.[6] `^` r6);
    return st;
  }
  proc __stavx2_pos_avx2 (pOS:int) : int * int = {
    var r:int;
    var l:int;
    r <- 0;
    l <- 0;
    if ((0 < pOS)) {
      if ((pOS <= 4)) {
        r <- 1;
        l <- (pOS - 1);
      } else {
        if ((pOS = 10)) {
          r <- 2;
          l <- 0;
        } else {
          if ((pOS = 20)) {
            r <- 2;
            l <- 1;
          } else {
            if ((pOS = 5)) {
              r <- 2;
              l <- 2;
            } else {
              if ((pOS = 15)) {
                r <- 2;
                l <- 3;
              } else {
                if ((pOS = 16)) {
                  r <- 3;
                  l <- 0;
                } else {
                  if ((pOS = 7)) {
                    r <- 3;
                    l <- 1;
                  } else {
                    if ((pOS = 23)) {
                      r <- 3;
                      l <- 2;
                    } else {
                      if ((pOS = 14)) {
                        r <- 3;
                        l <- 3;
                      } else {
                        if ((pOS = 11)) {
                          r <- 4;
                          l <- 0;
                        } else {
                          if ((pOS = 22)) {
                            r <- 4;
                            l <- 1;
                          } else {
                            if ((pOS = 8)) {
                              r <- 4;
                              l <- 2;
                            } else {
                              if ((pOS = 19)) {
                                r <- 4;
                                l <- 3;
                              } else {
                                if ((pOS = 21)) {
                                  r <- 5;
                                  l <- 0;
                                } else {
                                  if ((pOS = 17)) {
                                    r <- 5;
                                    l <- 1;
                                  } else {
                                    if ((pOS = 13)) {
                                      r <- 5;
                                      l <- 2;
                                    } else {
                                      if ((pOS = 9)) {
                                        r <- 5;
                                        l <- 3;
                                      } else {
                                        if ((pOS = 6)) {
                                          r <- 6;
                                          l <- 0;
                                        } else {
                                          if ((pOS = 12)) {
                                            r <- 6;
                                            l <- 1;
                                          } else {
                                            if ((pOS = 18)) {
                                              r <- 6;
                                              l <- 2;
                                            } else {
                                              if ((pOS = 24)) {
                                                r <- 6;
                                                l <- 3;
                                              } else {
                                                
                                              }
                                            }
                                          }
                                        }
                                      }
                                    }
                                  }
                                }
                              }
                            }
                          }
                        }
                      }
                    }
                  }
                }
              }
            }
          }
        }
      }
    } else {
      
    }
    return (r, l);
  }
  proc __addratebit_avx2 (st:W256.t Array7.t, rATE_8:int) : W256.t Array7.t = {
    var t64:W64.t;
    var r:int;
    var l:int;
    var t256:W256.t;
    t64 <- (W64.of_int 1);
    t64 <- (t64 `<<` (W8.of_int (((8 * rATE_8) - 1) %% 64)));
    (r, l) <@ __stavx2_pos_avx2 (((rATE_8 - 1) %/ 8));
    if ((r = 0)) {
      t256 <- (VPBROADCAST_4u64 t64);
    } else {
      t256 <@ __u64_to_u256 (t64, l);
    }
    st.[r] <- (st.[r] `^` t256);
    return st;
  }
  proc _keccakf1600_4x_pround_ref (e:W256.t Array25.t, a:W256.t Array25.t,
                                   r8:W256.t, r56:W256.t) : W256.t Array25.t = {
    var c_571:W256.t Array5.t;
    var d_619:W256.t Array5.t;
    var t_574:W256.t;
    var t_577:W256.t;
    var t_580:W256.t;
    var t_583:W256.t;
    var t_586:W256.t;
    var b_606:W256.t Array5.t;
    var t_593:W256.t;
    var t_596:W256.t;
    var t_599:W256.t;
    var t_602:W256.t;
    var t_607:W256.t;
    var t_608:W256.t;
    var t_609:W256.t;
    var t_610:W256.t;
    var t_611:W256.t;
    var t_612:W256.t;
    var t_613:W256.t;
    var t_614:W256.t;
    var t_615:W256.t;
    var t_616:W256.t;
    var b_638:W256.t Array5.t;
    var t_622:W256.t;
    var t_625:W256.t;
    var t_628:W256.t;
    var t_631:W256.t;
    var t_634:W256.t;
    var t_639:W256.t;
    var t_640:W256.t;
    var t_641:W256.t;
    var t_642:W256.t;
    var t_643:W256.t;
    var t_644:W256.t;
    var t_645:W256.t;
    var t_646:W256.t;
    var t_647:W256.t;
    var t_648:W256.t;
    var b_671:W256.t Array5.t;
    var t_655:W256.t;
    var t_658:W256.t;
    var t_661:W256.t;
    var t_667:W256.t;
    var t_672:W256.t;
    var t_673:W256.t;
    var t_674:W256.t;
    var t_675:W256.t;
    var t_676:W256.t;
    var t_677:W256.t;
    var t_678:W256.t;
    var t_679:W256.t;
    var t_680:W256.t;
    var t_681:W256.t;
    var b_704:W256.t Array5.t;
    var t_688:W256.t;
    var t_691:W256.t;
    var t_694:W256.t;
    var t_697:W256.t;
    var t_705:W256.t;
    var t_706:W256.t;
    var t_707:W256.t;
    var t_708:W256.t;
    var t_709:W256.t;
    var t_710:W256.t;
    var t_711:W256.t;
    var t_712:W256.t;
    var t_713:W256.t;
    var t_714:W256.t;
    var b_736:W256.t Array5.t;
    var t_720:W256.t;
    var t_723:W256.t;
    var t_726:W256.t;
    var t_729:W256.t;
    var t_732:W256.t;
    var t_737:W256.t;
    var t_738:W256.t;
    var t_739:W256.t;
    var t_740:W256.t;
    var t_741:W256.t;
    var t_742:W256.t;
    var t_743:W256.t;
    var t_744:W256.t;
    var t_745:W256.t;
    var t_746:W256.t;
    b_606 <- witness;
    b_638 <- witness;
    b_671 <- witness;
    b_704 <- witness;
    b_736 <- witness;
    c_571 <- witness;
    d_619 <- witness;
    c_571.[0] <- a.[0];
    c_571.[1] <- a.[1];
    c_571.[2] <- a.[2];
    c_571.[3] <- a.[3];
    c_571.[4] <- a.[4];
    c_571.[0] <- (c_571.[0] `^` a.[5]);
    c_571.[1] <- (c_571.[1] `^` a.[6]);
    c_571.[2] <- (c_571.[2] `^` a.[7]);
    c_571.[3] <- (c_571.[3] `^` a.[8]);
    c_571.[4] <- (c_571.[4] `^` a.[9]);
    c_571.[0] <- (c_571.[0] `^` a.[10]);
    c_571.[1] <- (c_571.[1] `^` a.[11]);
    c_571.[2] <- (c_571.[2] `^` a.[12]);
    c_571.[3] <- (c_571.[3] `^` a.[13]);
    c_571.[4] <- (c_571.[4] `^` a.[14]);
    c_571.[0] <- (c_571.[0] `^` a.[15]);
    c_571.[1] <- (c_571.[1] `^` a.[16]);
    c_571.[2] <- (c_571.[2] `^` a.[17]);
    c_571.[3] <- (c_571.[3] `^` a.[18]);
    c_571.[4] <- (c_571.[4] `^` a.[19]);
    c_571.[0] <- (c_571.[0] `^` a.[20]);
    c_571.[1] <- (c_571.[1] `^` a.[21]);
    c_571.[2] <- (c_571.[2] `^` a.[22]);
    c_571.[3] <- (c_571.[3] `^` a.[23]);
    c_571.[4] <- (c_571.[4] `^` a.[24]);
    d_619.[0] <- c_571.[1];
    t_574 <- (VPSLL_4u64 d_619.[0] (W128.of_int 1));
    d_619.[0] <- (VPSRL_4u64 d_619.[0] (W128.of_int 63));
    d_619.[0] <- (d_619.[0] `|` t_574);
    d_619.[0] <- (d_619.[0] `^` c_571.[4]);
    d_619.[1] <- c_571.[2];
    t_577 <- (VPSLL_4u64 d_619.[1] (W128.of_int 1));
    d_619.[1] <- (VPSRL_4u64 d_619.[1] (W128.of_int 63));
    d_619.[1] <- (d_619.[1] `|` t_577);
    d_619.[1] <- (d_619.[1] `^` c_571.[0]);
    d_619.[2] <- c_571.[3];
    t_580 <- (VPSLL_4u64 d_619.[2] (W128.of_int 1));
    d_619.[2] <- (VPSRL_4u64 d_619.[2] (W128.of_int 63));
    d_619.[2] <- (d_619.[2] `|` t_580);
    d_619.[2] <- (d_619.[2] `^` c_571.[1]);
    d_619.[3] <- c_571.[4];
    t_583 <- (VPSLL_4u64 d_619.[3] (W128.of_int 1));
    d_619.[3] <- (VPSRL_4u64 d_619.[3] (W128.of_int 63));
    d_619.[3] <- (d_619.[3] `|` t_583);
    d_619.[3] <- (d_619.[3] `^` c_571.[2]);
    d_619.[4] <- c_571.[0];
    t_586 <- (VPSLL_4u64 d_619.[4] (W128.of_int 1));
    d_619.[4] <- (VPSRL_4u64 d_619.[4] (W128.of_int 63));
    d_619.[4] <- (d_619.[4] `|` t_586);
    d_619.[4] <- (d_619.[4] `^` c_571.[3]);
    b_606.[0] <- a.[0];
    b_606.[0] <- (b_606.[0] `^` d_619.[0]);
    b_606.[1] <- a.[6];
    b_606.[1] <- (b_606.[1] `^` d_619.[1]);
    t_593 <- (VPSLL_4u64 b_606.[1] (W128.of_int 44));
    b_606.[1] <- (VPSRL_4u64 b_606.[1] (W128.of_int 20));
    b_606.[1] <- (b_606.[1] `|` t_593);
    b_606.[2] <- a.[12];
    b_606.[2] <- (b_606.[2] `^` d_619.[2]);
    t_596 <- (VPSLL_4u64 b_606.[2] (W128.of_int 43));
    b_606.[2] <- (VPSRL_4u64 b_606.[2] (W128.of_int 21));
    b_606.[2] <- (b_606.[2] `|` t_596);
    b_606.[3] <- a.[18];
    b_606.[3] <- (b_606.[3] `^` d_619.[3]);
    t_599 <- (VPSLL_4u64 b_606.[3] (W128.of_int 21));
    b_606.[3] <- (VPSRL_4u64 b_606.[3] (W128.of_int 43));
    b_606.[3] <- (b_606.[3] `|` t_599);
    b_606.[4] <- a.[24];
    b_606.[4] <- (b_606.[4] `^` d_619.[4]);
    t_602 <- (VPSLL_4u64 b_606.[4] (W128.of_int 14));
    b_606.[4] <- (VPSRL_4u64 b_606.[4] (W128.of_int 50));
    b_606.[4] <- (b_606.[4] `|` t_602);
    t_607 <- (VPANDN_256 b_606.[1] b_606.[2]);
    t_608 <- (t_607 `^` b_606.[0]);
    e.[0] <- t_608;
    t_609 <- (VPANDN_256 b_606.[2] b_606.[3]);
    t_610 <- (t_609 `^` b_606.[1]);
    e.[1] <- t_610;
    t_611 <- (VPANDN_256 b_606.[3] b_606.[4]);
    t_612 <- (t_611 `^` b_606.[2]);
    e.[2] <- t_612;
    t_613 <- (VPANDN_256 b_606.[4] b_606.[0]);
    t_614 <- (t_613 `^` b_606.[3]);
    e.[3] <- t_614;
    t_615 <- (VPANDN_256 b_606.[0] b_606.[1]);
    t_616 <- (t_615 `^` b_606.[4]);
    e.[4] <- t_616;
    b_638.[0] <- a.[3];
    b_638.[0] <- (b_638.[0] `^` d_619.[3]);
    t_622 <- (VPSLL_4u64 b_638.[0] (W128.of_int 28));
    b_638.[0] <- (VPSRL_4u64 b_638.[0] (W128.of_int 36));
    b_638.[0] <- (b_638.[0] `|` t_622);
    b_638.[1] <- a.[9];
    b_638.[1] <- (b_638.[1] `^` d_619.[4]);
    t_625 <- (VPSLL_4u64 b_638.[1] (W128.of_int 20));
    b_638.[1] <- (VPSRL_4u64 b_638.[1] (W128.of_int 44));
    b_638.[1] <- (b_638.[1] `|` t_625);
    b_638.[2] <- a.[10];
    b_638.[2] <- (b_638.[2] `^` d_619.[0]);
    t_628 <- (VPSLL_4u64 b_638.[2] (W128.of_int 3));
    b_638.[2] <- (VPSRL_4u64 b_638.[2] (W128.of_int 61));
    b_638.[2] <- (b_638.[2] `|` t_628);
    b_638.[3] <- a.[16];
    b_638.[3] <- (b_638.[3] `^` d_619.[1]);
    t_631 <- (VPSLL_4u64 b_638.[3] (W128.of_int 45));
    b_638.[3] <- (VPSRL_4u64 b_638.[3] (W128.of_int 19));
    b_638.[3] <- (b_638.[3] `|` t_631);
    b_638.[4] <- a.[22];
    b_638.[4] <- (b_638.[4] `^` d_619.[2]);
    t_634 <- (VPSLL_4u64 b_638.[4] (W128.of_int 61));
    b_638.[4] <- (VPSRL_4u64 b_638.[4] (W128.of_int 3));
    b_638.[4] <- (b_638.[4] `|` t_634);
    t_639 <- (VPANDN_256 b_638.[1] b_638.[2]);
    t_640 <- (t_639 `^` b_638.[0]);
    e.[5] <- t_640;
    t_641 <- (VPANDN_256 b_638.[2] b_638.[3]);
    t_642 <- (t_641 `^` b_638.[1]);
    e.[6] <- t_642;
    t_643 <- (VPANDN_256 b_638.[3] b_638.[4]);
    t_644 <- (t_643 `^` b_638.[2]);
    e.[7] <- t_644;
    t_645 <- (VPANDN_256 b_638.[4] b_638.[0]);
    t_646 <- (t_645 `^` b_638.[3]);
    e.[8] <- t_646;
    t_647 <- (VPANDN_256 b_638.[0] b_638.[1]);
    t_648 <- (t_647 `^` b_638.[4]);
    e.[9] <- t_648;
    b_671.[0] <- a.[1];
    b_671.[0] <- (b_671.[0] `^` d_619.[1]);
    t_655 <- (VPSLL_4u64 b_671.[0] (W128.of_int 1));
    b_671.[0] <- (VPSRL_4u64 b_671.[0] (W128.of_int 63));
    b_671.[0] <- (b_671.[0] `|` t_655);
    b_671.[1] <- a.[7];
    b_671.[1] <- (b_671.[1] `^` d_619.[2]);
    t_658 <- (VPSLL_4u64 b_671.[1] (W128.of_int 6));
    b_671.[1] <- (VPSRL_4u64 b_671.[1] (W128.of_int 58));
    b_671.[1] <- (b_671.[1] `|` t_658);
    b_671.[2] <- a.[13];
    b_671.[2] <- (b_671.[2] `^` d_619.[3]);
    t_661 <- (VPSLL_4u64 b_671.[2] (W128.of_int 25));
    b_671.[2] <- (VPSRL_4u64 b_671.[2] (W128.of_int 39));
    b_671.[2] <- (b_671.[2] `|` t_661);
    b_671.[3] <- a.[19];
    b_671.[3] <- (b_671.[3] `^` d_619.[4]);
    b_671.[3] <- (VPSHUFB_256 b_671.[3] r8);
    b_671.[4] <- a.[20];
    b_671.[4] <- (b_671.[4] `^` d_619.[0]);
    t_667 <- (VPSLL_4u64 b_671.[4] (W128.of_int 18));
    b_671.[4] <- (VPSRL_4u64 b_671.[4] (W128.of_int 46));
    b_671.[4] <- (b_671.[4] `|` t_667);
    t_672 <- (VPANDN_256 b_671.[1] b_671.[2]);
    t_673 <- (t_672 `^` b_671.[0]);
    e.[10] <- t_673;
    t_674 <- (VPANDN_256 b_671.[2] b_671.[3]);
    t_675 <- (t_674 `^` b_671.[1]);
    e.[11] <- t_675;
    t_676 <- (VPANDN_256 b_671.[3] b_671.[4]);
    t_677 <- (t_676 `^` b_671.[2]);
    e.[12] <- t_677;
    t_678 <- (VPANDN_256 b_671.[4] b_671.[0]);
    t_679 <- (t_678 `^` b_671.[3]);
    e.[13] <- t_679;
    t_680 <- (VPANDN_256 b_671.[0] b_671.[1]);
    t_681 <- (t_680 `^` b_671.[4]);
    e.[14] <- t_681;
    b_704.[0] <- a.[4];
    b_704.[0] <- (b_704.[0] `^` d_619.[4]);
    t_688 <- (VPSLL_4u64 b_704.[0] (W128.of_int 27));
    b_704.[0] <- (VPSRL_4u64 b_704.[0] (W128.of_int 37));
    b_704.[0] <- (b_704.[0] `|` t_688);
    b_704.[1] <- a.[5];
    b_704.[1] <- (b_704.[1] `^` d_619.[0]);
    t_691 <- (VPSLL_4u64 b_704.[1] (W128.of_int 36));
    b_704.[1] <- (VPSRL_4u64 b_704.[1] (W128.of_int 28));
    b_704.[1] <- (b_704.[1] `|` t_691);
    b_704.[2] <- a.[11];
    b_704.[2] <- (b_704.[2] `^` d_619.[1]);
    t_694 <- (VPSLL_4u64 b_704.[2] (W128.of_int 10));
    b_704.[2] <- (VPSRL_4u64 b_704.[2] (W128.of_int 54));
    b_704.[2] <- (b_704.[2] `|` t_694);
    b_704.[3] <- a.[17];
    b_704.[3] <- (b_704.[3] `^` d_619.[2]);
    t_697 <- (VPSLL_4u64 b_704.[3] (W128.of_int 15));
    b_704.[3] <- (VPSRL_4u64 b_704.[3] (W128.of_int 49));
    b_704.[3] <- (b_704.[3] `|` t_697);
    b_704.[4] <- a.[23];
    b_704.[4] <- (b_704.[4] `^` d_619.[3]);
    b_704.[4] <- (VPSHUFB_256 b_704.[4] r56);
    t_705 <- (VPANDN_256 b_704.[1] b_704.[2]);
    t_706 <- (t_705 `^` b_704.[0]);
    e.[15] <- t_706;
    t_707 <- (VPANDN_256 b_704.[2] b_704.[3]);
    t_708 <- (t_707 `^` b_704.[1]);
    e.[16] <- t_708;
    t_709 <- (VPANDN_256 b_704.[3] b_704.[4]);
    t_710 <- (t_709 `^` b_704.[2]);
    e.[17] <- t_710;
    t_711 <- (VPANDN_256 b_704.[4] b_704.[0]);
    t_712 <- (t_711 `^` b_704.[3]);
    e.[18] <- t_712;
    t_713 <- (VPANDN_256 b_704.[0] b_704.[1]);
    t_714 <- (t_713 `^` b_704.[4]);
    e.[19] <- t_714;
    b_736.[0] <- a.[2];
    b_736.[0] <- (b_736.[0] `^` d_619.[2]);
    t_720 <- (VPSLL_4u64 b_736.[0] (W128.of_int 62));
    b_736.[0] <- (VPSRL_4u64 b_736.[0] (W128.of_int 2));
    b_736.[0] <- (b_736.[0] `|` t_720);
    b_736.[1] <- a.[8];
    b_736.[1] <- (b_736.[1] `^` d_619.[3]);
    t_723 <- (VPSLL_4u64 b_736.[1] (W128.of_int 55));
    b_736.[1] <- (VPSRL_4u64 b_736.[1] (W128.of_int 9));
    b_736.[1] <- (b_736.[1] `|` t_723);
    b_736.[2] <- a.[14];
    b_736.[2] <- (b_736.[2] `^` d_619.[4]);
    t_726 <- (VPSLL_4u64 b_736.[2] (W128.of_int 39));
    b_736.[2] <- (VPSRL_4u64 b_736.[2] (W128.of_int 25));
    b_736.[2] <- (b_736.[2] `|` t_726);
    b_736.[3] <- a.[15];
    b_736.[3] <- (b_736.[3] `^` d_619.[0]);
    t_729 <- (VPSLL_4u64 b_736.[3] (W128.of_int 41));
    b_736.[3] <- (VPSRL_4u64 b_736.[3] (W128.of_int 23));
    b_736.[3] <- (b_736.[3] `|` t_729);
    b_736.[4] <- a.[21];
    b_736.[4] <- (b_736.[4] `^` d_619.[1]);
    t_732 <- (VPSLL_4u64 b_736.[4] (W128.of_int 2));
    b_736.[4] <- (VPSRL_4u64 b_736.[4] (W128.of_int 62));
    b_736.[4] <- (b_736.[4] `|` t_732);
    t_737 <- (VPANDN_256 b_736.[1] b_736.[2]);
    t_738 <- (t_737 `^` b_736.[0]);
    e.[20] <- t_738;
    t_739 <- (VPANDN_256 b_736.[2] b_736.[3]);
    t_740 <- (t_739 `^` b_736.[1]);
    e.[21] <- t_740;
    t_741 <- (VPANDN_256 b_736.[3] b_736.[4]);
    t_742 <- (t_741 `^` b_736.[2]);
    e.[22] <- t_742;
    t_743 <- (VPANDN_256 b_736.[4] b_736.[0]);
    t_744 <- (t_743 `^` b_736.[3]);
    e.[23] <- t_744;
    t_745 <- (VPANDN_256 b_736.[0] b_736.[1]);
    t_746 <- (t_745 `^` b_736.[4]);
    e.[24] <- t_746;
    return e;
  }
  proc __keccakf1600_avx2x4_ref (a:W256.t Array25.t) : W256.t Array25.t = {
    var rC:W64.t Array24.t;
    var s_e:W256.t Array25.t;
    var e:W256.t Array25.t;
    var r8:W256.t;
    var r56:W256.t;
    var rc:W256.t;
    var t:W256.t;
    var c:int;
    rC <- witness;
    e <- witness;
    s_e <- witness;
    rC <- kECCAK1600_RC;
    e <- s_e;
    r8 <- rOL8.[0];
    r56 <- rOL56.[0];
    c <- 0;
    while ((c < 24)) {
      rc <- (VPBROADCAST_4u64 rC.[c]);
      e <@ _keccakf1600_4x_pround_ref (e, a, r8, r56);
      t <- (rc `^` e.[0]);
      e.[0] <- t;
      (a, e) <- (swap_ e a);
      rc <- (VPBROADCAST_4u64 rC.[(c + 1)]);
      a <@ _keccakf1600_4x_pround_ref (a, e, r8, r56);
      t <- (rc `^` a.[0]);
      a.[0] <- t;
      (a, e) <- (swap_ e a);
      c <- (c + 2);
    }
    return a;
  }
  proc _keccakf1600_avx2x4_ref (a:W256.t Array25.t) : W256.t Array25.t = {
    
    a <@ __keccakf1600_avx2x4_ref (a);
    return a;
  }
  proc __rol_4u64_rho56 (a:W256.t) : W256.t = {
    var r:W256.t;
    r <- (VPSHUFB_256 a rOL56.[0]);
    return r;
  }
  proc __rol_4u64_rho8 (a:W256.t) : W256.t = {
    var r:W256.t;
    r <- (VPSHUFB_256 a rOL8.[0]);
    return r;
  }
  proc __rol_4u64 (a:W256.t, o:int) : W256.t = {
    var r:W256.t;
    var t256:W256.t;
    r <- (VPSLL_4u64 a (W128.of_int o));
    t256 <- (VPSRL_4u64 a (W128.of_int (64 - o)));
    r <- (r `|` t256);
    return r;
  }
  proc __prepare_theta (a_4x:W256.t Array25.t) : W256.t * W256.t * W256.t *
                                                 W256.t * W256.t = {
    var ca:W256.t;
    var ce:W256.t;
    var ci:W256.t;
    var co:W256.t;
    var cu:W256.t;
    ca <- a_4x.[20];
    ca <- (ca `^` a_4x.[15]);
    ca <- (ca `^` a_4x.[10]);
    ca <- (ca `^` a_4x.[5]);
    ca <- (ca `^` a_4x.[0]);
    ce <- a_4x.[21];
    ce <- (ce `^` a_4x.[16]);
    ce <- (ce `^` a_4x.[11]);
    ce <- (ce `^` a_4x.[6]);
    ce <- (ce `^` a_4x.[1]);
    ci <- a_4x.[22];
    ci <- (ci `^` a_4x.[17]);
    ci <- (ci `^` a_4x.[12]);
    ci <- (ci `^` a_4x.[7]);
    ci <- (ci `^` a_4x.[2]);
    co <- a_4x.[23];
    co <- (co `^` a_4x.[18]);
    co <- (co `^` a_4x.[13]);
    co <- (co `^` a_4x.[8]);
    co <- (co `^` a_4x.[3]);
    cu <- a_4x.[24];
    cu <- (cu `^` a_4x.[19]);
    cu <- (cu `^` a_4x.[14]);
    cu <- (cu `^` a_4x.[9]);
    cu <- (cu `^` a_4x.[4]);
    return (ca, ce, ci, co, cu);
  }
  proc __first (ca:W256.t, ce:W256.t, ci:W256.t, co:W256.t, cu:W256.t) : 
  W256.t * W256.t * W256.t * W256.t * W256.t = {
    var da:W256.t;
    var de:W256.t;
    var di:W256.t;
    var do_0:W256.t;
    var du:W256.t;
    var ce1:W256.t;
    var ci1:W256.t;
    var co1:W256.t;
    var cu1:W256.t;
    var ca1:W256.t;
    ce1 <@ __rol_4u64 (ce, 1);
    da <- (cu `^` ce1);
    ci1 <@ __rol_4u64 (ci, 1);
    de <- (ca `^` ci1);
    co1 <@ __rol_4u64 (co, 1);
    di <- (ce `^` co1);
    cu1 <@ __rol_4u64 (cu, 1);
    do_0 <- (ci `^` cu1);
    ca1 <@ __rol_4u64 (ca, 1);
    du <- (co `^` ca1);
    return (da, de, di, do_0, du);
  }
  proc __second_even (a_4x:W256.t Array25.t, e_4x:W256.t Array25.t,
                      rc_index:W256.t, ca:W256.t, ce:W256.t, ci:W256.t,
                      co:W256.t, cu:W256.t, da:W256.t, de:W256.t, di:W256.t,
                      do_0:W256.t, du:W256.t) : W256.t Array25.t *
                                                W256.t Array25.t * W256.t *
                                                W256.t * W256.t * W256.t *
                                                W256.t = {
    var t256:W256.t;
    var bba:W256.t;
    var bbe:W256.t;
    var bbi:W256.t;
    var bbo:W256.t;
    var bbu:W256.t;
    t256 <- a_4x.[0];
    t256 <- (t256 `^` da);
    a_4x.[0] <- t256;
    bba <- t256;
    t256 <- a_4x.[6];
    t256 <- (t256 `^` de);
    a_4x.[6] <- t256;
    bbe <@ __rol_4u64 (t256, 44);
    t256 <- a_4x.[12];
    t256 <- (t256 `^` di);
    a_4x.[12] <- t256;
    bbi <@ __rol_4u64 (t256, 43);
    t256 <- (VPANDN_256 bbe bbi);
    t256 <- (t256 `^` bba);
    t256 <- (t256 `^` rc_index);
    e_4x.[0] <- t256;
    ca <- t256;
    t256 <- a_4x.[18];
    t256 <- (t256 `^` do_0);
    a_4x.[18] <- t256;
    bbo <@ __rol_4u64 (t256, 21);
    t256 <- (VPANDN_256 bbi bbo);
    t256 <- (t256 `^` bbe);
    e_4x.[1] <- t256;
    ce <- t256;
    t256 <- a_4x.[24];
    t256 <- (t256 `^` du);
    a_4x.[24] <- t256;
    bbu <@ __rol_4u64 (t256, 14);
    t256 <- (VPANDN_256 bbo bbu);
    t256 <- (t256 `^` bbi);
    e_4x.[2] <- t256;
    ci <- t256;
    t256 <- (VPANDN_256 bbu bba);
    t256 <- (t256 `^` bbo);
    e_4x.[3] <- t256;
    co <- t256;
    t256 <- (VPANDN_256 bba bbe);
    t256 <- (t256 `^` bbu);
    e_4x.[4] <- t256;
    cu <- t256;
    return (a_4x, e_4x, ca, ce, ci, co, cu);
  }
  proc __third_even (a_4x:W256.t Array25.t, e_4x:W256.t Array25.t, ca:W256.t,
                     ce:W256.t, ci:W256.t, co:W256.t, cu:W256.t, da:W256.t,
                     de:W256.t, di:W256.t, do_0:W256.t, du:W256.t) : 
  W256.t Array25.t * W256.t Array25.t * W256.t * W256.t * W256.t * W256.t *
  W256.t = {
    var t256:W256.t;
    var bga:W256.t;
    var bge:W256.t;
    var bgi:W256.t;
    var bgo:W256.t;
    var bgu:W256.t;
    t256 <- a_4x.[3];
    t256 <- (t256 `^` do_0);
    a_4x.[3] <- t256;
    bga <@ __rol_4u64 (t256, 28);
    t256 <- a_4x.[9];
    t256 <- (t256 `^` du);
    a_4x.[9] <- t256;
    bge <@ __rol_4u64 (t256, 20);
    t256 <- a_4x.[10];
    t256 <- (t256 `^` da);
    a_4x.[10] <- t256;
    bgi <@ __rol_4u64 (t256, 3);
    t256 <- (VPANDN_256 bge bgi);
    t256 <- (t256 `^` bga);
    e_4x.[5] <- t256;
    ca <- (ca `^` t256);
    t256 <- a_4x.[16];
    t256 <- (t256 `^` de);
    a_4x.[16] <- t256;
    bgo <@ __rol_4u64 (t256, 45);
    t256 <- (VPANDN_256 bgi bgo);
    t256 <- (t256 `^` bge);
    e_4x.[6] <- t256;
    ce <- (ce `^` t256);
    t256 <- a_4x.[22];
    t256 <- (t256 `^` di);
    a_4x.[22] <- t256;
    bgu <@ __rol_4u64 (t256, 61);
    t256 <- (VPANDN_256 bgo bgu);
    t256 <- (t256 `^` bgi);
    e_4x.[7] <- t256;
    ci <- (ci `^` t256);
    t256 <- (VPANDN_256 bgu bga);
    t256 <- (t256 `^` bgo);
    e_4x.[8] <- t256;
    co <- (co `^` t256);
    t256 <- (VPANDN_256 bga bge);
    t256 <- (t256 `^` bgu);
    e_4x.[9] <- t256;
    cu <- (cu `^` t256);
    return (a_4x, e_4x, ca, ce, ci, co, cu);
  }
  proc __fourth_even (a_4x:W256.t Array25.t, e_4x:W256.t Array25.t,
                      ca:W256.t, ce:W256.t, ci:W256.t, co:W256.t, cu:W256.t,
                      da:W256.t, de:W256.t, di:W256.t, do_0:W256.t, du:W256.t) : 
  W256.t Array25.t * W256.t Array25.t * W256.t * W256.t * W256.t * W256.t *
  W256.t = {
    var t256:W256.t;
    var bka:W256.t;
    var bke:W256.t;
    var bki:W256.t;
    var bko:W256.t;
    var bku:W256.t;
    t256 <- a_4x.[1];
    t256 <- (t256 `^` de);
    a_4x.[1] <- t256;
    bka <@ __rol_4u64 (t256, 1);
    t256 <- a_4x.[7];
    t256 <- (t256 `^` di);
    a_4x.[7] <- t256;
    bke <@ __rol_4u64 (t256, 6);
    t256 <- a_4x.[13];
    t256 <- (t256 `^` do_0);
    a_4x.[13] <- t256;
    bki <@ __rol_4u64 (t256, 25);
    t256 <- (VPANDN_256 bke bki);
    t256 <- (t256 `^` bka);
    e_4x.[10] <- t256;
    ca <- (ca `^` t256);
    t256 <- a_4x.[19];
    t256 <- (t256 `^` du);
    a_4x.[19] <- t256;
    bko <@ __rol_4u64_rho8 (t256);
    t256 <- (VPANDN_256 bki bko);
    t256 <- (t256 `^` bke);
    e_4x.[11] <- t256;
    ce <- (ce `^` t256);
    t256 <- a_4x.[20];
    t256 <- (t256 `^` da);
    a_4x.[20] <- t256;
    bku <@ __rol_4u64 (t256, 18);
    t256 <- (VPANDN_256 bko bku);
    t256 <- (t256 `^` bki);
    e_4x.[12] <- t256;
    ci <- (ci `^` t256);
    t256 <- (VPANDN_256 bku bka);
    t256 <- (t256 `^` bko);
    e_4x.[13] <- t256;
    co <- (co `^` t256);
    t256 <- (VPANDN_256 bka bke);
    t256 <- (t256 `^` bku);
    e_4x.[14] <- t256;
    cu <- (cu `^` t256);
    return (a_4x, e_4x, ca, ce, ci, co, cu);
  }
  proc __fifth_even (a_4x:W256.t Array25.t, e_4x:W256.t Array25.t, ca:W256.t,
                     ce:W256.t, ci:W256.t, co:W256.t, cu:W256.t, da:W256.t,
                     de:W256.t, di:W256.t, do_0:W256.t, du:W256.t) : 
  W256.t Array25.t * W256.t Array25.t * W256.t * W256.t * W256.t * W256.t *
  W256.t = {
    var t256:W256.t;
    var bma:W256.t;
    var bme:W256.t;
    var bmi:W256.t;
    var bmo:W256.t;
    var bmu:W256.t;
    t256 <- a_4x.[4];
    t256 <- (t256 `^` du);
    a_4x.[4] <- t256;
    bma <@ __rol_4u64 (t256, 27);
    t256 <- a_4x.[5];
    t256 <- (t256 `^` da);
    a_4x.[5] <- t256;
    bme <@ __rol_4u64 (t256, 36);
    t256 <- a_4x.[11];
    t256 <- (t256 `^` de);
    a_4x.[11] <- t256;
    bmi <@ __rol_4u64 (t256, 10);
    t256 <- (VPANDN_256 bme bmi);
    t256 <- (t256 `^` bma);
    e_4x.[15] <- t256;
    ca <- (ca `^` t256);
    t256 <- a_4x.[17];
    t256 <- (t256 `^` di);
    a_4x.[17] <- t256;
    bmo <@ __rol_4u64 (t256, 15);
    t256 <- (VPANDN_256 bmi bmo);
    t256 <- (t256 `^` bme);
    e_4x.[16] <- t256;
    ce <- (ce `^` t256);
    t256 <- a_4x.[23];
    t256 <- (t256 `^` do_0);
    a_4x.[23] <- t256;
    bmu <@ __rol_4u64_rho56 (t256);
    t256 <- (VPANDN_256 bmo bmu);
    t256 <- (t256 `^` bmi);
    e_4x.[17] <- t256;
    ci <- (ci `^` t256);
    t256 <- (VPANDN_256 bmu bma);
    t256 <- (t256 `^` bmo);
    e_4x.[18] <- t256;
    co <- (co `^` t256);
    t256 <- (VPANDN_256 bma bme);
    t256 <- (t256 `^` bmu);
    e_4x.[19] <- t256;
    cu <- (cu `^` t256);
    return (a_4x, e_4x, ca, ce, ci, co, cu);
  }
  proc __sixth_even (a_4x:W256.t Array25.t, e_4x:W256.t Array25.t, ca:W256.t,
                     ce:W256.t, ci:W256.t, co:W256.t, cu:W256.t, da:W256.t,
                     de:W256.t, di:W256.t, do_0:W256.t, du:W256.t) : 
  W256.t Array25.t * W256.t Array25.t * W256.t * W256.t * W256.t * W256.t *
  W256.t = {
    var t256:W256.t;
    var bsa:W256.t;
    var bse:W256.t;
    var bsi:W256.t;
    var bso:W256.t;
    var bsu:W256.t;
    t256 <- a_4x.[2];
    t256 <- (t256 `^` di);
    a_4x.[2] <- t256;
    bsa <@ __rol_4u64 (t256, 62);
    t256 <- a_4x.[8];
    t256 <- (t256 `^` do_0);
    a_4x.[8] <- t256;
    bse <@ __rol_4u64 (t256, 55);
    t256 <- a_4x.[14];
    t256 <- (t256 `^` du);
    a_4x.[14] <- t256;
    bsi <@ __rol_4u64 (t256, 39);
    t256 <- (VPANDN_256 bse bsi);
    t256 <- (t256 `^` bsa);
    e_4x.[20] <- t256;
    ca <- (ca `^` t256);
    t256 <- a_4x.[15];
    t256 <- (t256 `^` da);
    a_4x.[15] <- t256;
    bso <@ __rol_4u64 (t256, 41);
    t256 <- (VPANDN_256 bsi bso);
    t256 <- (t256 `^` bse);
    e_4x.[21] <- t256;
    ce <- (ce `^` t256);
    t256 <- a_4x.[21];
    t256 <- (t256 `^` de);
    a_4x.[21] <- t256;
    bsu <@ __rol_4u64 (t256, 2);
    t256 <- (VPANDN_256 bso bsu);
    t256 <- (t256 `^` bsi);
    e_4x.[22] <- t256;
    ci <- (ci `^` t256);
    t256 <- (VPANDN_256 bsu bsa);
    t256 <- (t256 `^` bso);
    e_4x.[23] <- t256;
    co <- (co `^` t256);
    t256 <- (VPANDN_256 bsa bse);
    t256 <- (t256 `^` bsu);
    e_4x.[24] <- t256;
    cu <- (cu `^` t256);
    return (a_4x, e_4x, ca, ce, ci, co, cu);
  }
  proc __second_odd (a_4x:W256.t Array25.t, e_4x:W256.t Array25.t,
                     rc_index:W256.t, ca:W256.t, ce:W256.t, ci:W256.t,
                     co:W256.t, cu:W256.t, da:W256.t, de:W256.t, di:W256.t,
                     do_0:W256.t, du:W256.t) : W256.t Array25.t *
                                               W256.t Array25.t * W256.t *
                                               W256.t * W256.t * W256.t *
                                               W256.t = {
    var t256:W256.t;
    var bba:W256.t;
    var bbe:W256.t;
    var bbi:W256.t;
    var bbo:W256.t;
    var bbu:W256.t;
    t256 <- a_4x.[0];
    t256 <- (t256 `^` da);
    a_4x.[0] <- t256;
    bba <- t256;
    t256 <- a_4x.[6];
    t256 <- (t256 `^` de);
    a_4x.[6] <- t256;
    bbe <@ __rol_4u64 (t256, 44);
    t256 <- a_4x.[12];
    t256 <- (t256 `^` di);
    a_4x.[12] <- t256;
    bbi <@ __rol_4u64 (t256, 43);
    t256 <- (VPANDN_256 bbe bbi);
    t256 <- (t256 `^` bba);
    t256 <- (t256 `^` rc_index);
    e_4x.[0] <- t256;
    ca <- t256;
    t256 <- a_4x.[18];
    t256 <- (t256 `^` do_0);
    a_4x.[18] <- t256;
    bbo <@ __rol_4u64 (t256, 21);
    t256 <- (VPANDN_256 bbi bbo);
    t256 <- (t256 `^` bbe);
    e_4x.[1] <- t256;
    ce <- t256;
    t256 <- a_4x.[24];
    t256 <- (t256 `^` du);
    a_4x.[24] <- t256;
    bbu <@ __rol_4u64 (t256, 14);
    t256 <- (VPANDN_256 bbo bbu);
    t256 <- (t256 `^` bbi);
    e_4x.[2] <- t256;
    ci <- t256;
    t256 <- (VPANDN_256 bbu bba);
    t256 <- (t256 `^` bbo);
    e_4x.[3] <- t256;
    co <- t256;
    t256 <- (VPANDN_256 bba bbe);
    t256 <- (t256 `^` bbu);
    e_4x.[4] <- t256;
    cu <- t256;
    return (a_4x, e_4x, ca, ce, ci, co, cu);
  }
  proc __third_odd (a_4x:W256.t Array25.t, e_4x:W256.t Array25.t, ca:W256.t,
                    ce:W256.t, ci:W256.t, co:W256.t, cu:W256.t, da:W256.t,
                    de:W256.t, di:W256.t, do_0:W256.t, du:W256.t) : W256.t Array25.t *
                                                                    W256.t Array25.t *
                                                                    W256.t *
                                                                    W256.t *
                                                                    W256.t *
                                                                    W256.t *
                                                                    W256.t = {
    var t256:W256.t;
    var bga:W256.t;
    var bge:W256.t;
    var bgi:W256.t;
    var bgo:W256.t;
    var bgu:W256.t;
    t256 <- a_4x.[3];
    t256 <- (t256 `^` do_0);
    a_4x.[3] <- t256;
    bga <@ __rol_4u64 (t256, 28);
    t256 <- a_4x.[9];
    t256 <- (t256 `^` du);
    a_4x.[9] <- t256;
    bge <@ __rol_4u64 (t256, 20);
    t256 <- a_4x.[10];
    t256 <- (t256 `^` da);
    a_4x.[10] <- t256;
    bgi <@ __rol_4u64 (t256, 3);
    t256 <- (VPANDN_256 bge bgi);
    t256 <- (t256 `^` bga);
    e_4x.[5] <- t256;
    ca <- (ca `^` t256);
    t256 <- a_4x.[16];
    t256 <- (t256 `^` de);
    a_4x.[16] <- t256;
    bgo <@ __rol_4u64 (t256, 45);
    t256 <- (VPANDN_256 bgi bgo);
    t256 <- (t256 `^` bge);
    e_4x.[6] <- t256;
    ce <- (ce `^` t256);
    t256 <- a_4x.[22];
    t256 <- (t256 `^` di);
    a_4x.[22] <- t256;
    bgu <@ __rol_4u64 (t256, 61);
    t256 <- (VPANDN_256 bgo bgu);
    t256 <- (t256 `^` bgi);
    e_4x.[7] <- t256;
    ci <- (ci `^` t256);
    t256 <- (VPANDN_256 bgu bga);
    t256 <- (t256 `^` bgo);
    e_4x.[8] <- t256;
    co <- (co `^` t256);
    t256 <- (VPANDN_256 bga bge);
    t256 <- (t256 `^` bgu);
    e_4x.[9] <- t256;
    cu <- (cu `^` t256);
    return (a_4x, e_4x, ca, ce, ci, co, cu);
  }
  proc __fourth_odd (a_4x:W256.t Array25.t, e_4x:W256.t Array25.t, ca:W256.t,
                     ce:W256.t, ci:W256.t, co:W256.t, cu:W256.t, da:W256.t,
                     de:W256.t, di:W256.t, do_0:W256.t, du:W256.t) : 
  W256.t Array25.t * W256.t Array25.t * W256.t * W256.t * W256.t * W256.t *
  W256.t = {
    var t256:W256.t;
    var bka:W256.t;
    var bke:W256.t;
    var bki:W256.t;
    var bko:W256.t;
    var bku:W256.t;
    t256 <- a_4x.[1];
    t256 <- (t256 `^` de);
    a_4x.[1] <- t256;
    bka <@ __rol_4u64 (t256, 1);
    t256 <- a_4x.[7];
    t256 <- (t256 `^` di);
    a_4x.[7] <- t256;
    bke <@ __rol_4u64 (t256, 6);
    t256 <- a_4x.[13];
    t256 <- (t256 `^` do_0);
    a_4x.[13] <- t256;
    bki <@ __rol_4u64 (t256, 25);
    t256 <- (VPANDN_256 bke bki);
    t256 <- (t256 `^` bka);
    e_4x.[10] <- t256;
    ca <- (ca `^` t256);
    t256 <- a_4x.[19];
    t256 <- (t256 `^` du);
    a_4x.[19] <- t256;
    bko <@ __rol_4u64_rho8 (t256);
    t256 <- (VPANDN_256 bki bko);
    t256 <- (t256 `^` bke);
    e_4x.[11] <- t256;
    ce <- (ce `^` t256);
    t256 <- a_4x.[20];
    t256 <- (t256 `^` da);
    a_4x.[20] <- t256;
    bku <@ __rol_4u64 (t256, 18);
    t256 <- (VPANDN_256 bko bku);
    t256 <- (t256 `^` bki);
    e_4x.[12] <- t256;
    ci <- (ci `^` t256);
    t256 <- (VPANDN_256 bku bka);
    t256 <- (t256 `^` bko);
    e_4x.[13] <- t256;
    co <- (co `^` t256);
    t256 <- (VPANDN_256 bka bke);
    t256 <- (t256 `^` bku);
    e_4x.[14] <- t256;
    cu <- (cu `^` t256);
    return (a_4x, e_4x, ca, ce, ci, co, cu);
  }
  proc __fifth_odd (a_4x:W256.t Array25.t, e_4x:W256.t Array25.t, ca:W256.t,
                    ce:W256.t, ci:W256.t, co:W256.t, cu:W256.t, da:W256.t,
                    de:W256.t, di:W256.t, do_0:W256.t, du:W256.t) : W256.t Array25.t *
                                                                    W256.t Array25.t *
                                                                    W256.t *
                                                                    W256.t *
                                                                    W256.t *
                                                                    W256.t *
                                                                    W256.t = {
    var t256:W256.t;
    var bma:W256.t;
    var bme:W256.t;
    var bmi:W256.t;
    var bmo:W256.t;
    var bmu:W256.t;
    t256 <- a_4x.[4];
    t256 <- (t256 `^` du);
    a_4x.[4] <- t256;
    bma <@ __rol_4u64 (t256, 27);
    t256 <- a_4x.[5];
    t256 <- (t256 `^` da);
    a_4x.[5] <- t256;
    bme <@ __rol_4u64 (t256, 36);
    t256 <- a_4x.[11];
    t256 <- (t256 `^` de);
    a_4x.[11] <- t256;
    bmi <@ __rol_4u64 (t256, 10);
    t256 <- (VPANDN_256 bme bmi);
    t256 <- (t256 `^` bma);
    e_4x.[15] <- t256;
    ca <- (ca `^` t256);
    t256 <- a_4x.[17];
    t256 <- (t256 `^` di);
    a_4x.[17] <- t256;
    bmo <@ __rol_4u64 (t256, 15);
    t256 <- (VPANDN_256 bmi bmo);
    t256 <- (t256 `^` bme);
    e_4x.[16] <- t256;
    ce <- (ce `^` t256);
    t256 <- a_4x.[23];
    t256 <- (t256 `^` do_0);
    a_4x.[23] <- t256;
    bmu <@ __rol_4u64_rho56 (t256);
    t256 <- (VPANDN_256 bmo bmu);
    t256 <- (t256 `^` bmi);
    e_4x.[17] <- t256;
    ci <- (ci `^` t256);
    t256 <- (VPANDN_256 bmu bma);
    t256 <- (t256 `^` bmo);
    e_4x.[18] <- t256;
    co <- (co `^` t256);
    t256 <- (VPANDN_256 bma bme);
    t256 <- (t256 `^` bmu);
    e_4x.[19] <- t256;
    cu <- (cu `^` t256);
    return (a_4x, e_4x, ca, ce, ci, co, cu);
  }
  proc __sixth_odd (a_4x:W256.t Array25.t, e_4x:W256.t Array25.t, ca:W256.t,
                    ce:W256.t, ci:W256.t, co:W256.t, cu:W256.t, da:W256.t,
                    de:W256.t, di:W256.t, do_0:W256.t, du:W256.t) : W256.t Array25.t *
                                                                    W256.t Array25.t *
                                                                    W256.t *
                                                                    W256.t *
                                                                    W256.t *
                                                                    W256.t *
                                                                    W256.t = {
    var t256:W256.t;
    var bsa:W256.t;
    var bse:W256.t;
    var bsi:W256.t;
    var bso:W256.t;
    var bsu:W256.t;
    t256 <- a_4x.[2];
    t256 <- (t256 `^` di);
    a_4x.[2] <- t256;
    bsa <@ __rol_4u64 (t256, 62);
    t256 <- a_4x.[8];
    t256 <- (t256 `^` do_0);
    a_4x.[8] <- t256;
    bse <@ __rol_4u64 (t256, 55);
    t256 <- a_4x.[14];
    t256 <- (t256 `^` du);
    a_4x.[14] <- t256;
    bsi <@ __rol_4u64 (t256, 39);
    t256 <- (VPANDN_256 bse bsi);
    t256 <- (t256 `^` bsa);
    e_4x.[20] <- t256;
    ca <- (ca `^` t256);
    t256 <- a_4x.[15];
    t256 <- (t256 `^` da);
    a_4x.[15] <- t256;
    bso <@ __rol_4u64 (t256, 41);
    t256 <- (VPANDN_256 bsi bso);
    t256 <- (t256 `^` bse);
    e_4x.[21] <- t256;
    ce <- (ce `^` t256);
    t256 <- a_4x.[21];
    t256 <- (t256 `^` de);
    a_4x.[21] <- t256;
    bsu <@ __rol_4u64 (t256, 2);
    t256 <- (VPANDN_256 bso bsu);
    t256 <- (t256 `^` bsi);
    e_4x.[22] <- t256;
    ci <- (ci `^` t256);
    t256 <- (VPANDN_256 bsu bsa);
    t256 <- (t256 `^` bso);
    e_4x.[23] <- t256;
    co <- (co `^` t256);
    t256 <- (VPANDN_256 bsa bse);
    t256 <- (t256 `^` bsu);
    e_4x.[24] <- t256;
    cu <- (cu `^` t256);
    return (a_4x, e_4x, ca, ce, ci, co, cu);
  }
  proc __second_last (a_4x:W256.t Array25.t, e_4x:W256.t Array25.t,
                      rc_index:W256.t, da:W256.t, de:W256.t, di:W256.t,
                      do_0:W256.t, du:W256.t) : W256.t Array25.t *
                                                W256.t Array25.t = {
    var t256:W256.t;
    var bba:W256.t;
    var bbe:W256.t;
    var bbi:W256.t;
    var bbo:W256.t;
    var bbu:W256.t;
    t256 <- a_4x.[0];
    t256 <- (t256 `^` da);
    a_4x.[0] <- t256;
    bba <- t256;
    t256 <- a_4x.[6];
    t256 <- (t256 `^` de);
    a_4x.[6] <- t256;
    bbe <@ __rol_4u64 (t256, 44);
    t256 <- a_4x.[12];
    t256 <- (t256 `^` di);
    a_4x.[12] <- t256;
    bbi <@ __rol_4u64 (t256, 43);
    t256 <- (VPANDN_256 bbe bbi);
    t256 <- (t256 `^` bba);
    t256 <- (t256 `^` rc_index);
    e_4x.[0] <- t256;
    t256 <- a_4x.[18];
    t256 <- (t256 `^` do_0);
    a_4x.[18] <- t256;
    bbo <@ __rol_4u64 (t256, 21);
    t256 <- (VPANDN_256 bbi bbo);
    t256 <- (t256 `^` bbe);
    e_4x.[1] <- t256;
    t256 <- a_4x.[24];
    t256 <- (t256 `^` du);
    a_4x.[24] <- t256;
    bbu <@ __rol_4u64 (t256, 14);
    t256 <- (VPANDN_256 bbo bbu);
    t256 <- (t256 `^` bbi);
    e_4x.[2] <- t256;
    t256 <- (VPANDN_256 bbu bba);
    t256 <- (t256 `^` bbo);
    e_4x.[3] <- t256;
    t256 <- (VPANDN_256 bba bbe);
    t256 <- (t256 `^` bbu);
    e_4x.[4] <- t256;
    return (a_4x, e_4x);
  }
  proc __third_last (a_4x:W256.t Array25.t, e_4x:W256.t Array25.t, da:W256.t,
                     de:W256.t, di:W256.t, do_0:W256.t, du:W256.t) : 
  W256.t Array25.t * W256.t Array25.t = {
    var t256:W256.t;
    var bga:W256.t;
    var bge:W256.t;
    var bgi:W256.t;
    var bgo:W256.t;
    var bgu:W256.t;
    t256 <- a_4x.[3];
    t256 <- (t256 `^` do_0);
    a_4x.[3] <- t256;
    bga <@ __rol_4u64 (t256, 28);
    t256 <- a_4x.[9];
    t256 <- (t256 `^` du);
    a_4x.[9] <- t256;
    bge <@ __rol_4u64 (t256, 20);
    t256 <- a_4x.[10];
    t256 <- (t256 `^` da);
    a_4x.[10] <- t256;
    bgi <@ __rol_4u64 (t256, 3);
    t256 <- (VPANDN_256 bge bgi);
    t256 <- (t256 `^` bga);
    e_4x.[5] <- t256;
    t256 <- a_4x.[16];
    t256 <- (t256 `^` de);
    a_4x.[16] <- t256;
    bgo <@ __rol_4u64 (t256, 45);
    t256 <- (VPANDN_256 bgi bgo);
    t256 <- (t256 `^` bge);
    e_4x.[6] <- t256;
    t256 <- a_4x.[22];
    t256 <- (t256 `^` di);
    a_4x.[22] <- t256;
    bgu <@ __rol_4u64 (t256, 61);
    t256 <- (VPANDN_256 bgo bgu);
    t256 <- (t256 `^` bgi);
    e_4x.[7] <- t256;
    t256 <- (VPANDN_256 bgu bga);
    t256 <- (t256 `^` bgo);
    e_4x.[8] <- t256;
    t256 <- (VPANDN_256 bga bge);
    t256 <- (t256 `^` bgu);
    e_4x.[9] <- t256;
    return (a_4x, e_4x);
  }
  proc __fourth_last (a_4x:W256.t Array25.t, e_4x:W256.t Array25.t,
                      da:W256.t, de:W256.t, di:W256.t, do_0:W256.t, du:W256.t) : 
  W256.t Array25.t * W256.t Array25.t = {
    var t256:W256.t;
    var bka:W256.t;
    var bke:W256.t;
    var bki:W256.t;
    var bko:W256.t;
    var bku:W256.t;
    t256 <- a_4x.[1];
    t256 <- (t256 `^` de);
    a_4x.[1] <- t256;
    bka <@ __rol_4u64 (t256, 1);
    t256 <- a_4x.[7];
    t256 <- (t256 `^` di);
    a_4x.[7] <- t256;
    bke <@ __rol_4u64 (t256, 6);
    t256 <- a_4x.[13];
    t256 <- (t256 `^` do_0);
    a_4x.[13] <- t256;
    bki <@ __rol_4u64 (t256, 25);
    t256 <- (VPANDN_256 bke bki);
    t256 <- (t256 `^` bka);
    e_4x.[10] <- t256;
    t256 <- a_4x.[19];
    t256 <- (t256 `^` du);
    a_4x.[19] <- t256;
    bko <@ __rol_4u64_rho8 (t256);
    t256 <- (VPANDN_256 bki bko);
    t256 <- (t256 `^` bke);
    e_4x.[11] <- t256;
    t256 <- a_4x.[20];
    t256 <- (t256 `^` da);
    a_4x.[20] <- t256;
    bku <@ __rol_4u64 (t256, 18);
    t256 <- (VPANDN_256 bko bku);
    t256 <- (t256 `^` bki);
    e_4x.[12] <- t256;
    t256 <- (VPANDN_256 bku bka);
    t256 <- (t256 `^` bko);
    e_4x.[13] <- t256;
    t256 <- (VPANDN_256 bka bke);
    t256 <- (t256 `^` bku);
    e_4x.[14] <- t256;
    return (a_4x, e_4x);
  }
  proc __fifth_last (a_4x:W256.t Array25.t, e_4x:W256.t Array25.t, da:W256.t,
                     de:W256.t, di:W256.t, do_0:W256.t, du:W256.t) : 
  W256.t Array25.t * W256.t Array25.t = {
    var t256:W256.t;
    var bma:W256.t;
    var bme:W256.t;
    var bmi:W256.t;
    var bmo:W256.t;
    var bmu:W256.t;
    t256 <- a_4x.[4];
    t256 <- (t256 `^` du);
    a_4x.[4] <- t256;
    bma <@ __rol_4u64 (t256, 27);
    t256 <- a_4x.[5];
    t256 <- (t256 `^` da);
    a_4x.[5] <- t256;
    bme <@ __rol_4u64 (t256, 36);
    t256 <- a_4x.[11];
    t256 <- (t256 `^` de);
    a_4x.[11] <- t256;
    bmi <@ __rol_4u64 (t256, 10);
    t256 <- (VPANDN_256 bme bmi);
    t256 <- (t256 `^` bma);
    e_4x.[15] <- t256;
    t256 <- a_4x.[17];
    t256 <- (t256 `^` di);
    a_4x.[17] <- t256;
    bmo <@ __rol_4u64 (t256, 15);
    t256 <- (VPANDN_256 bmi bmo);
    t256 <- (t256 `^` bme);
    e_4x.[16] <- t256;
    t256 <- a_4x.[23];
    t256 <- (t256 `^` do_0);
    a_4x.[23] <- t256;
    bmu <@ __rol_4u64_rho56 (t256);
    t256 <- (VPANDN_256 bmo bmu);
    t256 <- (t256 `^` bmi);
    e_4x.[17] <- t256;
    t256 <- (VPANDN_256 bmu bma);
    t256 <- (t256 `^` bmo);
    e_4x.[18] <- t256;
    t256 <- (VPANDN_256 bma bme);
    t256 <- (t256 `^` bmu);
    e_4x.[19] <- t256;
    return (a_4x, e_4x);
  }
  proc __sixth_last (a_4x:W256.t Array25.t, e_4x:W256.t Array25.t, da:W256.t,
                     de:W256.t, di:W256.t, do_0:W256.t, du:W256.t) : 
  W256.t Array25.t * W256.t Array25.t = {
    var t256:W256.t;
    var bsa:W256.t;
    var bse:W256.t;
    var bsi:W256.t;
    var bso:W256.t;
    var bsu:W256.t;
    t256 <- a_4x.[2];
    t256 <- (t256 `^` di);
    a_4x.[2] <- t256;
    bsa <@ __rol_4u64 (t256, 62);
    t256 <- a_4x.[8];
    t256 <- (t256 `^` do_0);
    a_4x.[8] <- t256;
    bse <@ __rol_4u64 (t256, 55);
    t256 <- a_4x.[14];
    t256 <- (t256 `^` du);
    a_4x.[14] <- t256;
    bsi <@ __rol_4u64 (t256, 39);
    t256 <- (VPANDN_256 bse bsi);
    t256 <- (t256 `^` bsa);
    e_4x.[20] <- t256;
    t256 <- a_4x.[15];
    t256 <- (t256 `^` da);
    a_4x.[15] <- t256;
    bso <@ __rol_4u64 (t256, 41);
    t256 <- (VPANDN_256 bsi bso);
    t256 <- (t256 `^` bse);
    e_4x.[21] <- t256;
    t256 <- a_4x.[21];
    t256 <- (t256 `^` de);
    a_4x.[21] <- t256;
    bsu <@ __rol_4u64 (t256, 2);
    t256 <- (VPANDN_256 bso bsu);
    t256 <- (t256 `^` bsi);
    e_4x.[22] <- t256;
    t256 <- (VPANDN_256 bsu bsa);
    t256 <- (t256 `^` bso);
    e_4x.[23] <- t256;
    t256 <- (VPANDN_256 bsa bse);
    t256 <- (t256 `^` bsu);
    e_4x.[24] <- t256;
    return (a_4x, e_4x);
  }
  proc _theta_rho_pi_chi_iota_prepare_theta_even (a_4x:W256.t Array25.t,
                                                  e_4x:W256.t Array25.t,
                                                  rc_index:W256.t, ca:W256.t,
                                                  ce:W256.t, ci:W256.t,
                                                  co:W256.t, cu:W256.t) : 
  W256.t Array25.t * W256.t Array25.t * W256.t * W256.t * W256.t * W256.t *
  W256.t = {
    var da:W256.t;
    var de:W256.t;
    var di:W256.t;
    var do_0:W256.t;
    var du:W256.t;
    (da, de, di, do_0, du) <@ __first (ca, ce, ci, co, cu);
    (a_4x, e_4x, ca, ce, ci, co, cu) <@ __second_even (a_4x, e_4x, rc_index,
    ca, ce, ci, co, cu, da, de, di, do_0, du);
    (a_4x, e_4x, ca, ce, ci, co, cu) <@ __third_even (a_4x, e_4x, ca, 
    ce, ci, co, cu, da, de, di, do_0, du);
    (a_4x, e_4x, ca, ce, ci, co, cu) <@ __fourth_even (a_4x, e_4x, ca, 
    ce, ci, co, cu, da, de, di, do_0, du);
    (a_4x, e_4x, ca, ce, ci, co, cu) <@ __fifth_even (a_4x, e_4x, ca, 
    ce, ci, co, cu, da, de, di, do_0, du);
    (a_4x, e_4x, ca, ce, ci, co, cu) <@ __sixth_even (a_4x, e_4x, ca, 
    ce, ci, co, cu, da, de, di, do_0, du);
    return (a_4x, e_4x, ca, ce, ci, co, cu);
  }
  proc _theta_rho_pi_chi_iota_prepare_theta_odd (a_4x:W256.t Array25.t,
                                                 e_4x:W256.t Array25.t,
                                                 rc_index:W256.t, ca:W256.t,
                                                 ce:W256.t, ci:W256.t,
                                                 co:W256.t, cu:W256.t) : 
  W256.t Array25.t * W256.t Array25.t * W256.t * W256.t * W256.t * W256.t *
  W256.t = {
    var da:W256.t;
    var de:W256.t;
    var di:W256.t;
    var do_0:W256.t;
    var du:W256.t;
    (da, de, di, do_0, du) <@ __first (ca, ce, ci, co, cu);
    (a_4x, e_4x, ca, ce, ci, co, cu) <@ __second_odd (a_4x, e_4x, rc_index,
    ca, ce, ci, co, cu, da, de, di, do_0, du);
    (a_4x, e_4x, ca, ce, ci, co, cu) <@ __third_odd (a_4x, e_4x, ca, 
    ce, ci, co, cu, da, de, di, do_0, du);
    (a_4x, e_4x, ca, ce, ci, co, cu) <@ __fourth_odd (a_4x, e_4x, ca, 
    ce, ci, co, cu, da, de, di, do_0, du);
    (a_4x, e_4x, ca, ce, ci, co, cu) <@ __fifth_odd (a_4x, e_4x, ca, 
    ce, ci, co, cu, da, de, di, do_0, du);
    (a_4x, e_4x, ca, ce, ci, co, cu) <@ __sixth_odd (a_4x, e_4x, ca, 
    ce, ci, co, cu, da, de, di, do_0, du);
    return (a_4x, e_4x, ca, ce, ci, co, cu);
  }
  proc __theta_rho_pi_chi_iota (a_4x:W256.t Array25.t, e_4x:W256.t Array25.t,
                                rc_index:W256.t, ca:W256.t, ce:W256.t,
                                ci:W256.t, co:W256.t, cu:W256.t) : W256.t Array25.t *
                                                                   W256.t Array25.t = {
    var da:W256.t;
    var de:W256.t;
    var di:W256.t;
    var do_0:W256.t;
    var du:W256.t;
    (da, de, di, do_0, du) <@ __first (ca, ce, ci, co, cu);
    (a_4x, e_4x) <@ __second_last (a_4x, e_4x, rc_index, da, de, di, 
    do_0, du);
    (a_4x, e_4x) <@ __third_last (a_4x, e_4x, da, de, di, do_0, du);
    (a_4x, e_4x) <@ __fourth_last (a_4x, e_4x, da, de, di, do_0, du);
    (a_4x, e_4x) <@ __fifth_last (a_4x, e_4x, da, de, di, do_0, du);
    (a_4x, e_4x) <@ __sixth_last (a_4x, e_4x, da, de, di, do_0, du);
    return (a_4x, e_4x);
  }
  proc __keccakf1600_avx2x4_alt (a_4x:W256.t Array25.t) : W256.t Array25.t = {
    var rC:W64.t Array24.t;
    var ca:W256.t;
    var ce:W256.t;
    var ci:W256.t;
    var co:W256.t;
    var cu:W256.t;
    var rc_index:W256.t;
    var e_4x:W256.t Array25.t;
    e_4x <- witness;
    rC <- witness;
    rC <- kECCAK1600_RC;
    (ca, ce, ci, co, cu) <@ __prepare_theta (a_4x);
    rc_index <- (VPBROADCAST_4u64 rC.[0]);
    (a_4x, e_4x, ca, ce, ci, co, cu) <@ _theta_rho_pi_chi_iota_prepare_theta_even (
    a_4x, e_4x, rc_index, ca, ce, ci, co, cu);
    rc_index <- (VPBROADCAST_4u64 rC.[1]);
    (e_4x, a_4x, ca, ce, ci, co, cu) <@ _theta_rho_pi_chi_iota_prepare_theta_odd (
    e_4x, a_4x, rc_index, ca, ce, ci, co, cu);
    rc_index <- (VPBROADCAST_4u64 rC.[2]);
    (a_4x, e_4x, ca, ce, ci, co, cu) <@ _theta_rho_pi_chi_iota_prepare_theta_even (
    a_4x, e_4x, rc_index, ca, ce, ci, co, cu);
    rc_index <- (VPBROADCAST_4u64 rC.[3]);
    (e_4x, a_4x, ca, ce, ci, co, cu) <@ _theta_rho_pi_chi_iota_prepare_theta_odd (
    e_4x, a_4x, rc_index, ca, ce, ci, co, cu);
    rc_index <- (VPBROADCAST_4u64 rC.[4]);
    (a_4x, e_4x, ca, ce, ci, co, cu) <@ _theta_rho_pi_chi_iota_prepare_theta_even (
    a_4x, e_4x, rc_index, ca, ce, ci, co, cu);
    rc_index <- (VPBROADCAST_4u64 rC.[5]);
    (e_4x, a_4x, ca, ce, ci, co, cu) <@ _theta_rho_pi_chi_iota_prepare_theta_odd (
    e_4x, a_4x, rc_index, ca, ce, ci, co, cu);
    rc_index <- (VPBROADCAST_4u64 rC.[6]);
    (a_4x, e_4x, ca, ce, ci, co, cu) <@ _theta_rho_pi_chi_iota_prepare_theta_even (
    a_4x, e_4x, rc_index, ca, ce, ci, co, cu);
    rc_index <- (VPBROADCAST_4u64 rC.[7]);
    (e_4x, a_4x, ca, ce, ci, co, cu) <@ _theta_rho_pi_chi_iota_prepare_theta_odd (
    e_4x, a_4x, rc_index, ca, ce, ci, co, cu);
    rc_index <- (VPBROADCAST_4u64 rC.[8]);
    (a_4x, e_4x, ca, ce, ci, co, cu) <@ _theta_rho_pi_chi_iota_prepare_theta_even (
    a_4x, e_4x, rc_index, ca, ce, ci, co, cu);
    rc_index <- (VPBROADCAST_4u64 rC.[9]);
    (e_4x, a_4x, ca, ce, ci, co, cu) <@ _theta_rho_pi_chi_iota_prepare_theta_odd (
    e_4x, a_4x, rc_index, ca, ce, ci, co, cu);
    rc_index <- (VPBROADCAST_4u64 rC.[10]);
    (a_4x, e_4x, ca, ce, ci, co, cu) <@ _theta_rho_pi_chi_iota_prepare_theta_even (
    a_4x, e_4x, rc_index, ca, ce, ci, co, cu);
    rc_index <- (VPBROADCAST_4u64 rC.[11]);
    (e_4x, a_4x, ca, ce, ci, co, cu) <@ _theta_rho_pi_chi_iota_prepare_theta_odd (
    e_4x, a_4x, rc_index, ca, ce, ci, co, cu);
    rc_index <- (VPBROADCAST_4u64 rC.[12]);
    (a_4x, e_4x, ca, ce, ci, co, cu) <@ _theta_rho_pi_chi_iota_prepare_theta_even (
    a_4x, e_4x, rc_index, ca, ce, ci, co, cu);
    rc_index <- (VPBROADCAST_4u64 rC.[13]);
    (e_4x, a_4x, ca, ce, ci, co, cu) <@ _theta_rho_pi_chi_iota_prepare_theta_odd (
    e_4x, a_4x, rc_index, ca, ce, ci, co, cu);
    rc_index <- (VPBROADCAST_4u64 rC.[14]);
    (a_4x, e_4x, ca, ce, ci, co, cu) <@ _theta_rho_pi_chi_iota_prepare_theta_even (
    a_4x, e_4x, rc_index, ca, ce, ci, co, cu);
    rc_index <- (VPBROADCAST_4u64 rC.[15]);
    (e_4x, a_4x, ca, ce, ci, co, cu) <@ _theta_rho_pi_chi_iota_prepare_theta_odd (
    e_4x, a_4x, rc_index, ca, ce, ci, co, cu);
    rc_index <- (VPBROADCAST_4u64 rC.[16]);
    (a_4x, e_4x, ca, ce, ci, co, cu) <@ _theta_rho_pi_chi_iota_prepare_theta_even (
    a_4x, e_4x, rc_index, ca, ce, ci, co, cu);
    rc_index <- (VPBROADCAST_4u64 rC.[17]);
    (e_4x, a_4x, ca, ce, ci, co, cu) <@ _theta_rho_pi_chi_iota_prepare_theta_odd (
    e_4x, a_4x, rc_index, ca, ce, ci, co, cu);
    rc_index <- (VPBROADCAST_4u64 rC.[18]);
    (a_4x, e_4x, ca, ce, ci, co, cu) <@ _theta_rho_pi_chi_iota_prepare_theta_even (
    a_4x, e_4x, rc_index, ca, ce, ci, co, cu);
    rc_index <- (VPBROADCAST_4u64 rC.[19]);
    (e_4x, a_4x, ca, ce, ci, co, cu) <@ _theta_rho_pi_chi_iota_prepare_theta_odd (
    e_4x, a_4x, rc_index, ca, ce, ci, co, cu);
    rc_index <- (VPBROADCAST_4u64 rC.[20]);
    (a_4x, e_4x, ca, ce, ci, co, cu) <@ _theta_rho_pi_chi_iota_prepare_theta_even (
    a_4x, e_4x, rc_index, ca, ce, ci, co, cu);
    rc_index <- (VPBROADCAST_4u64 rC.[21]);
    (e_4x, a_4x, ca, ce, ci, co, cu) <@ _theta_rho_pi_chi_iota_prepare_theta_odd (
    e_4x, a_4x, rc_index, ca, ce, ci, co, cu);
    rc_index <- (VPBROADCAST_4u64 rC.[22]);
    (a_4x, e_4x, ca, ce, ci, co, cu) <@ _theta_rho_pi_chi_iota_prepare_theta_even (
    a_4x, e_4x, rc_index, ca, ce, ci, co, cu);
    rc_index <- (VPBROADCAST_4u64 rC.[23]);
    (e_4x, a_4x) <@ __theta_rho_pi_chi_iota (e_4x, a_4x, rc_index, ca, 
    ce, ci, co, cu);
    return a_4x;
  }
  proc _keccakf1600_avx2x4_alt (a:W256.t Array25.t) : W256.t Array25.t = {
    
    a <@ __keccakf1600_avx2x4_alt (a);
    return a;
  }
  proc __f1600_loopbody_native (st:W256.t Array25.t, rol8:W256.t Array1.t,
                                rol56:W256.t Array1.t, rC:W64.t Array24.t,
                                i:int, y10:W256.t, y14:W256.t, y8:W256.t,
                                y15:W256.t, y9:W256.t, y13:W256.t, y3:W256.t,
                                y7:W256.t, y2:W256.t) : W256.t Array25.t *
                                                        W256.t * W256.t *
                                                        W256.t * W256.t *
                                                        W256.t * W256.t *
                                                        W256.t * W256.t *
                                                        W256.t = {
    var i0:int;
    var i1:int;
    var i2:int;
    var i3:int;
    var i4:int;
    var i5:int;
    var i6:int;
    var i7:int;
    var i8:int;
    var i9:int;
    var i10:int;
    var i11:int;
    var i12:int;
    var i13:int;
    var i14:int;
    var i15:int;
    var i16:int;
    var i17:int;
    var i18:int;
    var i19:int;
    var i20:int;
    var i21:int;
    var i22:int;
    var i23:int;
    var y4:W256.t;
    var y0:W256.t;
    var y11:W256.t;
    var y12:W256.t;
    var y1:W256.t;
    var y6:W256.t;
    var y5:W256.t;
    i0 <- 0;
    i1 <- 1;
    i2 <- 2;
    i3 <- 3;
    i4 <- 4;
    i5 <- 5;
    i6 <- 6;
    i7 <- 9;
    i8 <- 10;
    i9 <- 13;
    i10 <- 14;
    i11 <- 16;
    i12 <- 17;
    i13 <- 19;
    i14 <- 20;
    i15 <- 23;
    i16 <- 7;
    i17 <- 8;
    i18 <- 11;
    i19 <- 12;
    i20 <- 15;
    i21 <- 18;
    i22 <- 21;
    i23 <- 22;
    y4 <- st.[i5];
    y0 <- (y9 `^` st.[i14]);
    st.[i16] <- y9;
    y9 <- y10;
    y11 <- st.[i6];
    y12 <- st.[i11];
    st.[i18] <- y3;
    y1 <- (y4 `^` st.[i8]);
    y10 <- st.[i2];
    st.[i17] <- y4;
    y12 <- (y12 `^` y3);
    y6 <- st.[i1];
    y4 <- st.[i10];
    st.[i21] <- y14;
    y0 <- (y0 `^` y1);
    y1 <- (y11 `^` y8);
    y11 <- (y7 `^` st.[i12]);
    st.[i20] <- y10;
    y12 <- (y12 `^` y1);
    y1 <- (y9 `^` y15);
    y3 <- st.[i7];
    st.[i19] <- y8;
    y11 <- (y11 `^` y1);
    y1 <- (y14 `^` st.[i9]);
    y12 <- (y12 `^` y6);
    y8 <- st.[i3];
    y11 <- (y11 `^` y10);
    y10 <- (y13 `^` st.[i15]);
    y3 <- (y3 `^` y4);
    st.[i22] <- y4;
    y4 <- (VPSRL_4u64 y12 (W128.of_int 63));
    y5 <- (VPSRL_4u64 y11 (W128.of_int 63));
    y0 <- (y0 `^` st.[i0]);
    y10 <- (y10 `^` y1);
    y1 <- st.[i4];
    y10 <- (y10 `^` y8);
    y14 <- y1;
    y1 <- (y2 `^` st.[i13]);
    st.[i23] <- y14;
    y1 <- (y1 `^` y3);
    y3 <- (VPSLL_4u64 y12 (W128.of_int 1));
    y3 <- (y3 `|` y4);
    y4 <- (VPSLL_4u64 y11 (W128.of_int 1));
    y1 <- (y1 `^` y14);
    y4 <- (y4 `|` y5);
    y14 <- (VPSRL_4u64 y10 (W128.of_int 63));
    y3 <- (y3 `^` y1);
    y5 <- (VPSLL_4u64 y10 (W128.of_int 1));
    y4 <- (y4 `^` y0);
    y5 <- (y5 `|` y14);
    y6 <- (y4 `^` y6);
    y5 <- (y5 `^` y12);
    y12 <- (VPSRL_4u64 y1 (W128.of_int 63));
    y1 <- (VPSLL_4u64 y1 (W128.of_int 1));
    y7 <- (y5 `^` y7);
    y9 <- (y5 `^` y9);
    y1 <- (y1 `|` y12);
    y12 <- (y3 `^` st.[i0]);
    y1 <- (y1 `^` y11);
    y11 <- (VPSRL_4u64 y0 (W128.of_int 63));
    y0 <- (VPSLL_4u64 y0 (W128.of_int 1));
    y13 <- (y1 `^` y13);
    y8 <- (y1 `^` y8);
    y0 <- (y0 `|` y11);
    y0 <- (y0 `^` y10);
    y10 <- (y4 `^` st.[i6]);
    y2 <- (y0 `^` y2);
    y11 <- (VPSRL_4u64 y10 (W128.of_int 20));
    y10 <- (VPSLL_4u64 y10 (W128.of_int 44));
    y10 <- (y10 `|` y11);
    y11 <- (y5 `^` y15);
    y15 <- (VPBROADCAST_4u64 rC.[(W64.to_uint (W64.of_int i))]);
    y14 <- (VPSRL_4u64 y11 (W128.of_int 21));
    y11 <- (VPSLL_4u64 y11 (W128.of_int 43));
    y11 <- (y11 `|` y14);
    y14 <- ((invw y10) `&` y11);
    y14 <- (y14 `^` y15);
    y15 <- (y14 `^` y12);
    y14 <- (VPSRL_4u64 y13 (W128.of_int 43));
    y13 <- (VPSLL_4u64 y13 (W128.of_int 21));
    st.[i0] <- y15;
    y13 <- (y13 `|` y14);
    y14 <- ((invw y11) `&` y13);
    y15 <- (y14 `^` y10);
    y14 <- (VPSRL_4u64 y2 (W128.of_int 50));
    y2 <- (VPSLL_4u64 y2 (W128.of_int 14));
    st.[i1] <- y15;
    y2 <- (y2 `|` y14);
    y14 <- ((invw y13) `&` y2);
    y11 <- (y14 `^` y11);
    st.[i2] <- y11;
    y11 <- ((invw y2) `&` y12);
    y12 <- ((invw y12) `&` y10);
    y11 <- (y11 `^` y13);
    st.[i3] <- y11;
    y11 <- (y12 `^` y2);
    y2 <- (VPSRL_4u64 y8 (W128.of_int 36));
    y8 <- (VPSLL_4u64 y8 (W128.of_int 28));
    st.[i4] <- y11;
    y8 <- (y8 `|` y2);
    y2 <- (y0 `^` st.[i7]);
    y10 <- (VPSRL_4u64 y2 (W128.of_int 44));
    y2 <- (VPSLL_4u64 y2 (W128.of_int 20));
    y2 <- (y2 `|` y10);
    y10 <- (y3 `^` st.[i8]);
    y11 <- (VPSRL_4u64 y10 (W128.of_int 61));
    y10 <- (VPSLL_4u64 y10 (W128.of_int 3));
    y10 <- (y10 `|` y11);
    y11 <- ((invw y2) `&` y10);
    y11 <- (y11 `^` y8);
    st.[i5] <- y11;
    y11 <- (y4 `^` st.[i11]);
    y12 <- (VPSRL_4u64 y11 (W128.of_int 19));
    y11 <- (VPSLL_4u64 y11 (W128.of_int 45));
    y11 <- (y11 `|` y12);
    y12 <- ((invw y10) `&` y11);
    y12 <- (y12 `^` y2);
    st.[i6] <- y12;
    y12 <- (VPSRL_4u64 y7 (W128.of_int 3));
    y7 <- (VPSLL_4u64 y7 (W128.of_int 61));
    y7 <- (y7 `|` y12);
    y12 <- ((invw y11) `&` y7);
    y10 <- (y12 `^` y10);
    y12 <- ((invw y7) `&` y8);
    y8 <- ((invw y8) `&` y2);
    y2 <- (VPSRL_4u64 y6 (W128.of_int 63));
    y6 <- (VPSLL_4u64 y6 (W128.of_int 1));
    y14 <- (y12 `^` y11);
    y6 <- (y6 `|` y2);
    y2 <- (VPSRL_4u64 y9 (W128.of_int 58));
    y12 <- (y8 `^` y7);
    y9 <- (VPSLL_4u64 y9 (W128.of_int 6));
    st.[i7] <- y12;
    y7 <- (y0 `^` st.[i13]);
    y9 <- (y9 `|` y2);
    y2 <- (y1 `^` st.[i9]);
    y7 <- (VPSHUFB_256 y7 rol8.[0]);
    y11 <- (VPSRL_4u64 y2 (W128.of_int 39));
    y2 <- (VPSLL_4u64 y2 (W128.of_int 25));
    y11 <- (y11 `|` y2);
    y2 <- ((invw y9) `&` y11);
    y8 <- ((invw y11) `&` y7);
    y12 <- (y2 `^` y6);
    y2 <- (y3 `^` st.[i14]);
    y8 <- (y8 `^` y9);
    st.[i8] <- y12;
    y12 <- (VPSRL_4u64 y2 (W128.of_int 46));
    y2 <- (VPSLL_4u64 y2 (W128.of_int 18));
    y2 <- (y12 `|` y2);
    y12 <- ((invw y7) `&` y2);
    y15 <- (y12 `^` y11);
    y11 <- ((invw y2) `&` y6);
    y6 <- ((invw y6) `&` y9);
    y12 <- (y11 `^` y7);
    st.[i9] <- y12;
    y12 <- (y6 `^` y2);
    y6 <- (y0 `^` st.[i23]);
    y0 <- (y0 `^` st.[i22]);
    st.[i10] <- y12;
    y2 <- (VPSRL_4u64 y6 (W128.of_int 37));
    y6 <- (VPSLL_4u64 y6 (W128.of_int 27));
    y2 <- (y2 `|` y6);
    y6 <- (y3 `^` st.[i17]);
    y3 <- (y3 `^` st.[i16]);
    y7 <- (VPSRL_4u64 y6 (W128.of_int 28));
    y6 <- (VPSLL_4u64 y6 (W128.of_int 36));
    y7 <- (y7 `|` y6);
    y6 <- (y4 `^` st.[i19]);
    y4 <- (y4 `^` st.[i18]);
    y12 <- (VPSRL_4u64 y6 (W128.of_int 54));
    y6 <- (VPSLL_4u64 y6 (W128.of_int 10));
    y12 <- (y12 `|` y6);
    y6 <- (y5 `^` st.[i12]);
    y5 <- (y5 `^` st.[i20]);
    y9 <- ((invw y7) `&` y12);
    y11 <- (VPSRL_4u64 y6 (W128.of_int 49));
    y6 <- (VPSLL_4u64 y6 (W128.of_int 15));
    y9 <- (y9 `^` y2);
    y11 <- (y11 `|` y6);
    y6 <- ((invw y12) `&` y11);
    y6 <- (y6 `^` y7);
    st.[i11] <- y6;
    y6 <- (y1 `^` st.[i15]);
    y1 <- (y1 `^` st.[i21]);
    y6 <- (VPSHUFB_256 y6 rol56.[0]);
    y13 <- ((invw y11) `&` y6);
    y13 <- (y13 `^` y12);
    st.[i12] <- y13;
    y13 <- ((invw y6) `&` y2);
    y2 <- ((invw y2) `&` y7);
    y2 <- (y2 `^` y6);
    y6 <- (VPSRL_4u64 y4 (W128.of_int 62));
    y13 <- (y13 `^` y11);
    st.[i13] <- y2;
    y2 <- (VPSRL_4u64 y5 (W128.of_int 2));
    y5 <- (VPSLL_4u64 y5 (W128.of_int 62));
    y2 <- (y2 `|` y5);
    y5 <- (VPSRL_4u64 y1 (W128.of_int 9));
    y1 <- (VPSLL_4u64 y1 (W128.of_int 55));
    y4 <- (VPSLL_4u64 y4 (W128.of_int 2));
    y1 <- (y5 `|` y1);
    y5 <- (VPSRL_4u64 y0 (W128.of_int 25));
    y4 <- (y6 `|` y4);
    y0 <- (VPSLL_4u64 y0 (W128.of_int 39));
    y5 <- (y5 `|` y0);
    y0 <- ((invw y1) `&` y5);
    y0 <- (y0 `^` y2);
    st.[i14] <- y0;
    y0 <- (VPSRL_4u64 y3 (W128.of_int 23));
    y3 <- (VPSLL_4u64 y3 (W128.of_int 41));
    y0 <- (y0 `|` y3);
    y7 <- ((invw y0) `&` y4);
    y3 <- ((invw y5) `&` y0);
    y7 <- (y7 `^` y5);
    y5 <- ((invw y4) `&` y2);
    y2 <- ((invw y2) `&` y1);
    y5 <- (y5 `^` y0);
    y3 <- (y3 `^` y1);
    y2 <- (y2 `^` y4);
    st.[i15] <- y5;
    return (st, y10, y14, y8, y15, y9, y13, y3, y7, y2);
  }
  proc __regs_fetch (st:W256.t Array25.t) : W256.t * W256.t * W256.t *
                                            W256.t * W256.t * W256.t *
                                            W256.t * W256.t * W256.t = {
    var y10:W256.t;
    var y14:W256.t;
    var y8:W256.t;
    var y15:W256.t;
    var y9:W256.t;
    var y13:W256.t;
    var y3:W256.t;
    var y7:W256.t;
    var y2:W256.t;
    y10 <- st.[7];
    y14 <- st.[8];
    y8 <- st.[11];
    y15 <- st.[12];
    y9 <- st.[15];
    y13 <- st.[18];
    y3 <- st.[21];
    y7 <- st.[22];
    y2 <- st.[24];
    return (y10, y14, y8, y15, y9, y13, y3, y7, y2);
  }
  proc __regs_unfetch (st:W256.t Array25.t, y10:W256.t, y14:W256.t,
                       y8:W256.t, y15:W256.t, y9:W256.t, y13:W256.t,
                       y3:W256.t, y7:W256.t, y2:W256.t) : W256.t Array25.t = {
    
    st.[7] <- y10;
    st.[8] <- y14;
    st.[11] <- y8;
    st.[12] <- y15;
    st.[15] <- y9;
    st.[18] <- y13;
    st.[21] <- y3;
    st.[22] <- y7;
    st.[24] <- y2;
    return st;
  }
  proc __keccakf1600_avx2x4_nat (st:W256.t Array25.t) : W256.t Array25.t = {
    var y10:W256.t;
    var y14:W256.t;
    var y8:W256.t;
    var y15:W256.t;
    var y9:W256.t;
    var y13:W256.t;
    var y3:W256.t;
    var y7:W256.t;
    var y2:W256.t;
    var rol8:W256.t Array1.t;
    var rol56:W256.t Array1.t;
    var rc:W64.t Array24.t;
    var i:int;
    rc <- witness;
    rol56 <- witness;
    rol8 <- witness;
    (y10, y14, y8, y15, y9, y13, y3, y7, y2) <@ __regs_fetch (st);
    rol8 <- rOL8;
    rol56 <- rOL56;
    rc <- kECCAK1600_RC;
    i <- 0;
    (st, y10, y14, y8, y15, y9, y13, y3, y7, y2) <@ __f1600_loopbody_native (
    st, rol8, rol56, rc, i, y10, y14, y8, y15, y9, y13, y3, y7, y2);
    i <- (i + 1);
    while ((i < 24)) {
      (st, y10, y14, y8, y15, y9, y13, y3, y7, y2) <@ __f1600_loopbody_native (
      st, rol8, rol56, rc, i, y10, y14, y8, y15, y9, y13, y3, y7, y2);
      i <- (i + 1);
    }
    st <@ __regs_unfetch (st, y10, y14, y8, y15, y9, y13, y3, y7, y2);
    return st;
  }
  proc _keccakf1600_avx2x4_nat (st:W256.t Array25.t) : W256.t Array25.t = {
    
    st <@ __keccakf1600_avx2x4_nat (st);
    return st;
  }
  proc _keccakf1600_avx2x4 (a:W256.t Array25.t) : W256.t Array25.t = {
    var kECCAK_F:int;
    kECCAK_F <@ __KECCAK_Fx4 ((2 + 512));
    if ((kECCAK_F = 256)) {
      a <@ _keccakf1600_avx2x4_alt (a);
    } else {
      if ((kECCAK_F = 512)) {
        a <@ _keccakf1600_avx2x4_nat (a);
      } else {
        a <@ _keccakf1600_avx2x4_ref (a);
      }
    }
    return a;
  }
  proc thash_x4_n____thash_x4 (out:W8.t Array128.t, in_0:W8.t Array128.t,
                               pkseed:W8.t Array32.t, adrs:W32.t Array8.t,
                               w67:W32.t Array8.t) : W8.t Array128.t = {
    var inc:int;
    var k:int;
    var v:W256.t;
    var st:W256.t Array25.t;
    var a:W256.t;
    var kpv:W256.t;
    var t:W64.t;
    var lo:W128.t;
    var hi:W128.t;
    var l:int;
    st <- witness;
    (* Erased call to spill *)
    inc <- (32 %/ 8);
    k <- 0;
    while ((k < inc)) {
      v <-
      (VPBROADCAST_4u64
      (get64_direct (WArray32.init8 (fun i => pkseed.[i])) (8 * k)));
      st.[k] <- v;
      k <- (k + 1);
    }
    a <- (get256_direct (WArray32.init32 (fun i => adrs.[i])) 0);
    a <- (VPSHUFB_256 a thash_x4_n__THASH_X4_BSWAP32);
    v <-
    (VPERMQ a
    (W8.of_int
    ((0 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((0 %% (2 ^ 2)) + ((2 ^ 2) * ((0 %% (2 ^ 2)) + ((2 ^ 2) * 0))))))));
    st.[(32 %/ 8)] <- v;
    v <-
    (VPERMQ a
    (W8.of_int
    ((1 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((1 %% (2 ^ 2)) + ((2 ^ 2) * ((1 %% (2 ^ 2)) + ((2 ^ 2) * 1))))))));
    st.[((32 %/ 8) + 1)] <- v;
    v <-
    (VPERMQ a
    (W8.of_int
    ((2 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((2 %% (2 ^ 2)) + ((2 ^ 2) * ((2 %% (2 ^ 2)) + ((2 ^ 2) * 2))))))));
    if ((0 = 1)) {
      kpv <-
      (VPBROADCAST_2u128
      (get128_direct (WArray32.init32 (fun i => w67.[i])) 32));
      kpv <- (VPSHUFB_256 kpv thash_x4_n__THASH_X4_KP);
      v <- (VPBLEND_8u32 v kpv (W8.of_int 170));
    } else {
      
    }
    st.[((32 %/ 8) + 2)] <- v;
    v <- (get256_direct (WArray32.init32 (fun i => w67.[i])) 0);
    v <- (VPSHUFB_256 v thash_x4_n__THASH_X4_BSWAP32);
    st.[((32 %/ 8) + 3)] <- v;
    inc <- (32 %/ 8);
    k <- 0;
    while ((k < inc)) {
      t <-
      (get64_direct (WArray128.init8 (fun i => in_0.[i]))
      ((0 * 32) + (8 * k)));
      lo <- (VMOV_64 t);
      t <-
      (get64_direct (WArray128.init8 (fun i => in_0.[i]))
      ((1 * 32) + (8 * k)));
      lo <- (VPINSR_2u64 lo t (W8.of_int 1));
      t <-
      (get64_direct (WArray128.init8 (fun i => in_0.[i]))
      ((2 * 32) + (8 * k)));
      hi <- (VMOV_64 t);
      t <-
      (get64_direct (WArray128.init8 (fun i => in_0.[i]))
      ((3 * 32) + (8 * k)));
      hi <- (VPINSR_2u64 hi t (W8.of_int 1));
      v <- (zeroextu256 lo);
      v <- (VINSERTI128 v hi (W8.of_int 1));
      st.[(((32 %/ 8) + 4) + k)] <- v;
      k <- (k + 1);
    }
    if (((((32 + 32) + 32) %/ 8) = ((136 %/ 8) - 1))) {
      v <- thash_x4_n__THASH_X4_PAD_9F;
      st.[(((32 + 32) + 32) %/ 8)] <- v;
    } else {
      v <- thash_x4_n__THASH_X4_PAD_1F;
      st.[(((32 + 32) + 32) %/ 8)] <- v;
      v <- thash_x4_n__THASH_X4_PAD_80;
      st.[((136 %/ 8) - 1)] <- v;
    }
    v <- (set0_256);
    k <- ((((32 + 32) + 32) %/ 8) + 1);
    while ((k < 25)) {
      if ((k <> ((136 %/ 8) - 1))) {
        st.[k] <- v;
      } else {
        
      }
      k <- (k + 1);
    }
    st <@ _keccakf1600_avx2x4 (st);
    (* Erased call to unspill *)
    l <- 0;
    while ((l < 4)) {
      inc <- (32 %/ 8);
      k <- 0;
      while ((k < inc)) {
        t <- (get64 (WArray800.init256 (fun i => st.[i])) ((4 * k) + l));
        out <-
        (Array128.init
        (WArray128.get8
        (WArray128.set64_direct (WArray128.init8 (fun i => out.[i]))
        ((l * 32) + (8 * k)) t)));
        k <- (k + 1);
      }
      l <- (l + 1);
    }
    return out;
  }
  proc thash_x4_n__thash_x4 (out:W8.t Array128.t, in_0:W8.t Array128.t,
                             pkseed:W8.t Array32.t, adrs:W32.t Array8.t,
                             w67:W32.t Array8.t) : W8.t Array128.t = {
    
    out <@ thash_x4_n____thash_x4 (out, in_0, pkseed, adrs, w67);
    return out;
  }
  proc thash_x4_n__thash_x4_io (io:W8.t Array128.t, pkseed:W8.t Array32.t,
                                adrs:W32.t Array8.t, w67:W32.t Array8.t) : 
  W8.t Array128.t = {
    var aux:W8.t Array128.t;
    aux <@ thash_x4_n____thash_x4 ((Array128.init (fun i => io.[(0 + i)])),
    io, pkseed, adrs, w67);
    io <-
    (Array128.init
    (fun i => (if (0 <= i < (0 + 128)) then aux.[(i - 0)] else io.[i])));
    return io;
  }
  proc thash_x4_n_kp____thash_x4 (out:W8.t Array128.t, in_0:W8.t Array128.t,
                                  pkseed:W8.t Array32.t, adrs:W32.t Array8.t,
                                  w67:W32.t Array12.t) : W8.t Array128.t = {
    var inc:int;
    var k:int;
    var v:W256.t;
    var st:W256.t Array25.t;
    var a:W256.t;
    var kpv:W256.t;
    var t:W64.t;
    var lo:W128.t;
    var hi:W128.t;
    var l:int;
    st <- witness;
    (* Erased call to spill *)
    inc <- (32 %/ 8);
    k <- 0;
    while ((k < inc)) {
      v <-
      (VPBROADCAST_4u64
      (get64_direct (WArray32.init8 (fun i => pkseed.[i])) (8 * k)));
      st.[k] <- v;
      k <- (k + 1);
    }
    a <- (get256_direct (WArray32.init32 (fun i => adrs.[i])) 0);
    a <- (VPSHUFB_256 a thash_x4_n_kp__THASH_X4_BSWAP32);
    v <-
    (VPERMQ a
    (W8.of_int
    ((0 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((0 %% (2 ^ 2)) + ((2 ^ 2) * ((0 %% (2 ^ 2)) + ((2 ^ 2) * 0))))))));
    st.[(32 %/ 8)] <- v;
    v <-
    (VPERMQ a
    (W8.of_int
    ((1 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((1 %% (2 ^ 2)) + ((2 ^ 2) * ((1 %% (2 ^ 2)) + ((2 ^ 2) * 1))))))));
    st.[((32 %/ 8) + 1)] <- v;
    v <-
    (VPERMQ a
    (W8.of_int
    ((2 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((2 %% (2 ^ 2)) + ((2 ^ 2) * ((2 %% (2 ^ 2)) + ((2 ^ 2) * 2))))))));
    if ((1 = 1)) {
      kpv <-
      (VPBROADCAST_2u128
      (get128_direct (WArray48.init32 (fun i => w67.[i])) 32));
      kpv <- (VPSHUFB_256 kpv thash_x4_n_kp__THASH_X4_KP);
      v <- (VPBLEND_8u32 v kpv (W8.of_int 170));
    } else {
      
    }
    st.[((32 %/ 8) + 2)] <- v;
    v <- (get256_direct (WArray48.init32 (fun i => w67.[i])) 0);
    v <- (VPSHUFB_256 v thash_x4_n_kp__THASH_X4_BSWAP32);
    st.[((32 %/ 8) + 3)] <- v;
    inc <- (32 %/ 8);
    k <- 0;
    while ((k < inc)) {
      t <-
      (get64_direct (WArray128.init8 (fun i => in_0.[i]))
      ((0 * 32) + (8 * k)));
      lo <- (VMOV_64 t);
      t <-
      (get64_direct (WArray128.init8 (fun i => in_0.[i]))
      ((1 * 32) + (8 * k)));
      lo <- (VPINSR_2u64 lo t (W8.of_int 1));
      t <-
      (get64_direct (WArray128.init8 (fun i => in_0.[i]))
      ((2 * 32) + (8 * k)));
      hi <- (VMOV_64 t);
      t <-
      (get64_direct (WArray128.init8 (fun i => in_0.[i]))
      ((3 * 32) + (8 * k)));
      hi <- (VPINSR_2u64 hi t (W8.of_int 1));
      v <- (zeroextu256 lo);
      v <- (VINSERTI128 v hi (W8.of_int 1));
      st.[(((32 %/ 8) + 4) + k)] <- v;
      k <- (k + 1);
    }
    if (((((32 + 32) + 32) %/ 8) = ((136 %/ 8) - 1))) {
      v <- thash_x4_n_kp__THASH_X4_PAD_9F;
      st.[(((32 + 32) + 32) %/ 8)] <- v;
    } else {
      v <- thash_x4_n_kp__THASH_X4_PAD_1F;
      st.[(((32 + 32) + 32) %/ 8)] <- v;
      v <- thash_x4_n_kp__THASH_X4_PAD_80;
      st.[((136 %/ 8) - 1)] <- v;
    }
    v <- (set0_256);
    k <- ((((32 + 32) + 32) %/ 8) + 1);
    while ((k < 25)) {
      if ((k <> ((136 %/ 8) - 1))) {
        st.[k] <- v;
      } else {
        
      }
      k <- (k + 1);
    }
    st <@ _keccakf1600_avx2x4 (st);
    (* Erased call to unspill *)
    l <- 0;
    while ((l < 4)) {
      inc <- (32 %/ 8);
      k <- 0;
      while ((k < inc)) {
        t <- (get64 (WArray800.init256 (fun i => st.[i])) ((4 * k) + l));
        out <-
        (Array128.init
        (WArray128.get8
        (WArray128.set64_direct (WArray128.init8 (fun i => out.[i]))
        ((l * 32) + (8 * k)) t)));
        k <- (k + 1);
      }
      l <- (l + 1);
    }
    return out;
  }
  proc thash_x4_n_kp__thash_x4 (out:W8.t Array128.t, in_0:W8.t Array128.t,
                                pkseed:W8.t Array32.t, adrs:W32.t Array8.t,
                                w67:W32.t Array12.t) : W8.t Array128.t = {
    
    out <@ thash_x4_n_kp____thash_x4 (out, in_0, pkseed, adrs, w67);
    return out;
  }
  proc thash_x4_2n____thash_x4 (out:W8.t Array128.t, in_0:W8.t Array256.t,
                                pkseed:W8.t Array32.t, adrs:W32.t Array8.t,
                                w67:W32.t Array8.t) : W8.t Array128.t = {
    var inc:int;
    var k:int;
    var v:W256.t;
    var st:W256.t Array25.t;
    var a:W256.t;
    var kpv:W256.t;
    var t:W64.t;
    var lo:W128.t;
    var hi:W128.t;
    var l:int;
    st <- witness;
    (* Erased call to spill *)
    inc <- (32 %/ 8);
    k <- 0;
    while ((k < inc)) {
      v <-
      (VPBROADCAST_4u64
      (get64_direct (WArray32.init8 (fun i => pkseed.[i])) (8 * k)));
      st.[k] <- v;
      k <- (k + 1);
    }
    a <- (get256_direct (WArray32.init32 (fun i => adrs.[i])) 0);
    a <- (VPSHUFB_256 a thash_x4_2n__THASH_X4_BSWAP32);
    v <-
    (VPERMQ a
    (W8.of_int
    ((0 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((0 %% (2 ^ 2)) + ((2 ^ 2) * ((0 %% (2 ^ 2)) + ((2 ^ 2) * 0))))))));
    st.[(32 %/ 8)] <- v;
    v <-
    (VPERMQ a
    (W8.of_int
    ((1 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((1 %% (2 ^ 2)) + ((2 ^ 2) * ((1 %% (2 ^ 2)) + ((2 ^ 2) * 1))))))));
    st.[((32 %/ 8) + 1)] <- v;
    v <-
    (VPERMQ a
    (W8.of_int
    ((2 %% (2 ^ 2)) +
    ((2 ^ 2) *
    ((2 %% (2 ^ 2)) + ((2 ^ 2) * ((2 %% (2 ^ 2)) + ((2 ^ 2) * 2))))))));
    if ((0 = 1)) {
      kpv <-
      (VPBROADCAST_2u128
      (get128_direct (WArray32.init32 (fun i => w67.[i])) 32));
      kpv <- (VPSHUFB_256 kpv thash_x4_2n__THASH_X4_KP);
      v <- (VPBLEND_8u32 v kpv (W8.of_int 170));
    } else {
      
    }
    st.[((32 %/ 8) + 2)] <- v;
    v <- (get256_direct (WArray32.init32 (fun i => w67.[i])) 0);
    v <- (VPSHUFB_256 v thash_x4_2n__THASH_X4_BSWAP32);
    st.[((32 %/ 8) + 3)] <- v;
    inc <- ((2 * 32) %/ 8);
    k <- 0;
    while ((k < inc)) {
      t <-
      (get64_direct (WArray256.init8 (fun i => in_0.[i]))
      ((0 * (2 * 32)) + (8 * k)));
      lo <- (VMOV_64 t);
      t <-
      (get64_direct (WArray256.init8 (fun i => in_0.[i]))
      ((1 * (2 * 32)) + (8 * k)));
      lo <- (VPINSR_2u64 lo t (W8.of_int 1));
      t <-
      (get64_direct (WArray256.init8 (fun i => in_0.[i]))
      ((2 * (2 * 32)) + (8 * k)));
      hi <- (VMOV_64 t);
      t <-
      (get64_direct (WArray256.init8 (fun i => in_0.[i]))
      ((3 * (2 * 32)) + (8 * k)));
      hi <- (VPINSR_2u64 hi t (W8.of_int 1));
      v <- (zeroextu256 lo);
      v <- (VINSERTI128 v hi (W8.of_int 1));
      st.[(((32 %/ 8) + 4) + k)] <- v;
      k <- (k + 1);
    }
    if (((((32 + 32) + (2 * 32)) %/ 8) = ((136 %/ 8) - 1))) {
      v <- thash_x4_2n__THASH_X4_PAD_9F;
      st.[(((32 + 32) + (2 * 32)) %/ 8)] <- v;
    } else {
      v <- thash_x4_2n__THASH_X4_PAD_1F;
      st.[(((32 + 32) + (2 * 32)) %/ 8)] <- v;
      v <- thash_x4_2n__THASH_X4_PAD_80;
      st.[((136 %/ 8) - 1)] <- v;
    }
    v <- (set0_256);
    k <- ((((32 + 32) + (2 * 32)) %/ 8) + 1);
    while ((k < 25)) {
      if ((k <> ((136 %/ 8) - 1))) {
        st.[k] <- v;
      } else {
        
      }
      k <- (k + 1);
    }
    st <@ _keccakf1600_avx2x4 (st);
    (* Erased call to unspill *)
    l <- 0;
    while ((l < 4)) {
      inc <- (32 %/ 8);
      k <- 0;
      while ((k < inc)) {
        t <- (get64 (WArray800.init256 (fun i => st.[i])) ((4 * k) + l));
        out <-
        (Array128.init
        (WArray128.get8
        (WArray128.set64_direct (WArray128.init8 (fun i => out.[i]))
        ((l * 32) + (8 * k)) t)));
        k <- (k + 1);
      }
      l <- (l + 1);
    }
    return out;
  }
  proc thash_x4_2n__thash_x4 (out:W8.t Array128.t, in_0:W8.t Array256.t,
                              pkseed:W8.t Array32.t, adrs:W32.t Array8.t,
                              w67:W32.t Array8.t) : W8.t Array128.t = {
    
    out <@ thash_x4_2n____thash_x4 (out, in_0, pkseed, adrs, w67);
    return out;
  }
  proc t_len_x4 (out:W8.t Array128.t, in_0:W8.t Array8576.t,
                 pkseed:W8.t Array32.t, adrs:W32.t Array8.t,
                 kp:W32.t Array4.t) : W8.t Array128.t = {
    var inc:int;
    var zero:W256.t;
    var k:int;
    var st:W256.t Array25.t;
    var t:W64.t;
    var l:int;
    var a:W32.t;
    var b:W32.t;
    var off:W64.t;
    var blk:W64.t;
    var x:W64.t;
    var c:W64.t;
    var  _0:W64.t;
    var  _1:W64.t;
    var  _2:W64.t;
    var  _3:W64.t;
    st <- witness;
    (* Erased call to spill *)
    zero <- (set0_256);
    k <- 0;
    while ((k < 25)) {
      st.[k] <- zero;
      k <- (k + 1);
    }
    inc <- (32 %/ 8);
    k <- 0;
    while ((k < inc)) {
      t <- (get64 (WArray32.init8 (fun i => pkseed.[i])) k);
      l <- 0;
      while ((l < 4)) {
        st <-
        (Array25.init
        (WArray800.get256
        (WArray800.set64 (WArray800.init256 (fun i => st.[i])) ((4 * k) + l)
        t)));
        l <- (l + 1);
      }
      k <- (k + 1);
    }
    k <- 0;
    while ((k < 4)) {
      a <- adrs.[(2 * k)];
      a <- (BSWAP_32 a);
      b <- adrs.[((2 * k) + 1)];
      b <- (BSWAP_32 b);
      l <- 0;
      while ((l < 4)) {
        st <-
        (Array25.init
        (WArray800.get256
        (WArray800.set32 (WArray800.init256 (fun i => st.[i]))
        (2 * ((4 * ((32 %/ 8) + k)) + l)) a)));
        st <-
        (Array25.init
        (WArray800.get256
        (WArray800.set32 (WArray800.init256 (fun i => st.[i]))
        ((2 * ((4 * ((32 %/ 8) + k)) + l)) + 1) b)));
        l <- (l + 1);
      }
      k <- (k + 1);
    }
    l <- 0;
    while ((l < 4)) {
      a <- kp.[l];
      a <- (BSWAP_32 a);
      st <-
      (Array25.init
      (WArray800.get256
      (WArray800.set32 (WArray800.init256 (fun i => st.[i]))
      ((2 * ((4 * ((32 %/ 8) + 2)) + l)) + 1) a)));
      l <- (l + 1);
    }
    inc <- (((136 - 32) - 32) %/ 8);
    k <- 0;
    while ((k < inc)) {
      l <- 0;
      while ((l < 4)) {
        t <-
        (get64_direct (WArray8576.init8 (fun i => in_0.[i]))
        ((l * (67 * 32)) + (8 * k)));
        st <-
        (Array25.init
        (WArray800.get256
        (WArray800.set64 (WArray800.init256 (fun i => st.[i]))
        ((4 * (((32 %/ 8) + 4) + k)) + l) t)));
        l <- (l + 1);
      }
      k <- (k + 1);
    }
    (* Erased call to spill *)
    st <@ _keccakf1600_avx2x4 (st);
    off <- (W64.of_int ((136 - 32) - 32));
    blk <- (W64.of_int 0);
    while ((blk \ult (W64.of_int (((67 * 32) - ((136 - 32) - 32)) %/ 136)))) {
      (* Erased call to unspill *)
       _0 <- (init_msf);
      inc <- (136 %/ 8);
      k <- 0;
      while ((k < inc)) {
        l <- 0;
        while ((l < 4)) {
          t <- (get64 (WArray800.init256 (fun i => st.[i])) ((4 * k) + l));
          x <-
          (get64_direct (WArray8576.init8 (fun i => in_0.[i]))
          (W64.to_uint
          (((W64.of_int (l * (67 * 32))) + off) + (W64.of_int (8 * k)))));
          t <- (t `^` x);
          st <-
          (Array25.init
          (WArray800.get256
          (WArray800.set64 (WArray800.init256 (fun i => st.[i]))
          ((4 * k) + l) t)));
          l <- (l + 1);
        }
        k <- (k + 1);
      }
      (* Erased call to spill *)
      st <@ _keccakf1600_avx2x4 (st);
      (* Erased call to unspill *)
       _1 <- (init_msf);
      off <- (off + (W64.of_int 136));
      blk <- (blk + (W64.of_int 1));
    }
    (* Erased call to unspill *)
     _2 <- (init_msf);
    inc <- ((((67 * 32) - ((136 - 32) - 32)) %% 136) %/ 8);
    k <- 0;
    while ((k < inc)) {
      l <- 0;
      while ((l < 4)) {
        t <- (get64 (WArray800.init256 (fun i => st.[i])) ((4 * k) + l));
        x <-
        (get64_direct (WArray8576.init8 (fun i => in_0.[i]))
        ((((l * (67 * 32)) + ((136 - 32) - 32)) +
         ((((67 * 32) - ((136 - 32) - 32)) %/ 136) * 136)) +
        (8 * k)));
        t <- (t `^` x);
        st <-
        (Array25.init
        (WArray800.get256
        (WArray800.set64 (WArray800.init256 (fun i => st.[i])) ((4 * k) + l)
        t)));
        l <- (l + 1);
      }
      k <- (k + 1);
    }
    c <- (W64.of_int 9223372036854775808);
    l <- 0;
    while ((l < 4)) {
      t <-
      (get64 (WArray800.init256 (fun i => st.[i]))
      ((4 * ((((67 * 32) - ((136 - 32) - 32)) %% 136) %/ 8)) + l));
      t <- (t `^` (W64.of_int 31));
      st <-
      (Array25.init
      (WArray800.get256
      (WArray800.set64 (WArray800.init256 (fun i => st.[i]))
      ((4 * ((((67 * 32) - ((136 - 32) - 32)) %% 136) %/ 8)) + l) t)));
      t <-
      (get64 (WArray800.init256 (fun i => st.[i]))
      ((4 * ((136 %/ 8) - 1)) + l));
      t <- (t `^` c);
      st <-
      (Array25.init
      (WArray800.get256
      (WArray800.set64 (WArray800.init256 (fun i => st.[i]))
      ((4 * ((136 %/ 8) - 1)) + l) t)));
      l <- (l + 1);
    }
    st <@ _keccakf1600_avx2x4 (st);
    (* Erased call to unspill *)
     _3 <- (init_msf);
    l <- 0;
    while ((l < 4)) {
      inc <- (32 %/ 8);
      k <- 0;
      while ((k < inc)) {
        t <- (get64 (WArray800.init256 (fun i => st.[i])) ((4 * k) + l));
        out <-
        (Array128.init
        (WArray128.get8
        (WArray128.set64_direct (WArray128.init8 (fun i => out.[i]))
        ((l * 32) + (8 * k)) t)));
        k <- (k + 1);
      }
      l <- (l + 1);
    }
    return out;
  }
  proc a_32____a_ilen_read_upto8_at (buf:W8.t Array32.t, offset:int,
                                     dELTA:int, lEN:int, tRAIL:int, cUR:int,
                                     aT:int) : int * int * int * int * W64.t = {
    var w:W64.t;
    var t16:W64.t;
    var t8:W64.t;
    if (((((lEN < 0) \/ (aT < cUR)) \/ ((cUR + 8) <= aT)) \/
        ((lEN = 0) /\ (tRAIL = 0)))) {
      w <- (W64.of_int 0);
    } else {
      if ((8 <= lEN)) {
        w <-
        (get64_direct (WArray32.init8 (fun i => buf.[i])) (offset + dELTA));
        w <@ __SHLQ (w, (aT - cUR));
        dELTA <- (dELTA + ((cUR + 8) - aT));
        lEN <- (lEN - ((cUR + 8) - aT));
        aT <- (cUR + 8);
      } else {
        if ((4 <= lEN)) {
          w <-
          (zeroextu64
          (get32_direct (WArray32.init8 (fun i => buf.[i])) (offset + dELTA))
          );
          w <@ __SHLQ (w, (aT - cUR));
          dELTA <-
          (dELTA + (((cUR + 8) <= (aT + 4)) ? ((cUR + 8) - aT) : 4));
          lEN <- (lEN - (((cUR + 8) <= (aT + 4)) ? ((cUR + 8) - aT) : 4));
          aT <- (((cUR + 8) <= (aT + 4)) ? (cUR + 8) : (aT + 4));
        } else {
          w <- (W64.of_int 0);
        }
        if (((aT < (cUR + 8)) /\ (2 <= lEN))) {
          t16 <-
          (zeroextu64
          (get16_direct (WArray32.init8 (fun i => buf.[i])) (offset + dELTA))
          );
          dELTA <-
          (dELTA + (((cUR + 8) <= (aT + 2)) ? ((cUR + 8) - aT) : 2));
          lEN <- (lEN - (((cUR + 8) <= (aT + 2)) ? ((cUR + 8) - aT) : 2));
          t16 <@ __SHLQ (t16, (aT - cUR));
          w <- (w `|` t16);
          aT <- (((cUR + 8) <= (aT + 2)) ? (cUR + 8) : (aT + 2));
        } else {
          
        }
        if (((aT < (cUR + 8)) /\ (1 <= lEN))) {
          t8 <-
          (zeroextu64
          (get8_direct (WArray32.init8 (fun i => buf.[i])) (offset + dELTA)));
          dELTA <- (dELTA + 1);
          lEN <- (lEN - 1);
          t8 <@ __SHLQ (t8, (aT - cUR));
          w <- (w `|` t8);
          aT <- (aT + 1);
        } else {
          
        }
        if (((aT < (cUR + 8)) /\ (tRAIL <> 0))) {
          t8 <- (W64.of_int (tRAIL %% 256));
          t8 <- (t8 `<<` (W8.of_int (8 * (aT - cUR))));
          w <- (w `|` t8);
          aT <- (aT + 1);
          tRAIL <- 0;
        } else {
          
        }
      }
    }
    return (dELTA, lEN, tRAIL, aT, w);
  }
  proc a_32____a_ilen_read_upto16_at (buf:W8.t Array32.t, offset:int,
                                      dELTA:int, lEN:int, tRAIL:int, cUR:int,
                                      aT:int) : int * int * int * int *
                                                W128.t = {
    var w:W128.t;
    var t64_0:W64.t;
    var t64_1:W64.t;
    if (((((lEN < 0) \/ (aT < cUR)) \/ ((cUR + 16) <= aT)) \/
        ((lEN = 0) /\ (tRAIL = 0)))) {
      w <- (set0_128);
    } else {
      if ((16 <= lEN)) {
        w <-
        (get128_direct (WArray32.init8 (fun i => buf.[i])) (offset + dELTA));
        w <@ __SHLDQ (w, (aT - cUR));
        dELTA <- (dELTA + (16 - (aT - cUR)));
        lEN <- (lEN - (16 - (aT - cUR)));
        aT <- (cUR + 16);
      } else {
        if (((cUR + 8) <= aT)) {
          w <- (set0_128);
          (dELTA, lEN, tRAIL, aT, t64_1) <@ a_32____a_ilen_read_upto8_at (
          buf, offset, dELTA, lEN, tRAIL, (cUR + 8), aT);
          w <- (VPINSR_2u64 w t64_1 (W8.of_int 1));
        } else {
          (dELTA, lEN, tRAIL, aT, t64_0) <@ a_32____a_ilen_read_upto8_at (
          buf, offset, dELTA, lEN, tRAIL, cUR, aT);
          w <- (VMOV_64 t64_0);
          (dELTA, lEN, tRAIL, aT, t64_1) <@ a_32____a_ilen_read_upto8_at (
          buf, offset, dELTA, lEN, tRAIL, (cUR + 8), aT);
          w <- (VPINSR_2u64 w t64_1 (W8.of_int 1));
        }
      }
    }
    return (dELTA, lEN, tRAIL, aT, w);
  }
  proc a_32____a_ilen_read_upto32_at (buf:W8.t Array32.t, offset:int,
                                      dELTA:int, lEN:int, tRAIL:int, cUR:int,
                                      aT:int) : int * int * int * int *
                                                W256.t = {
    var w:W256.t;
    var t128_0:W128.t;
    var t128_1:W128.t;
    if (((((lEN < 0) \/ (aT < cUR)) \/ ((cUR + 32) <= aT)) \/
        ((lEN = 0) /\ (tRAIL = 0)))) {
      w <- (set0_256);
    } else {
      if (((aT = cUR) /\ (32 <= lEN))) {
        w <-
        (get256_direct (WArray32.init8 (fun i => buf.[i])) (offset + dELTA));
        dELTA <- (dELTA + 32);
        lEN <- (lEN - 32);
        aT <- (aT + 32);
      } else {
        if (((cUR + 16) <= aT)) {
          w <- (set0_256);
          (dELTA, lEN, tRAIL, aT, t128_1) <@ a_32____a_ilen_read_upto16_at (
          buf, offset, dELTA, lEN, tRAIL, (cUR + 16), aT);
          w <- (VINSERTI128 w t128_1 (W8.of_int 1));
        } else {
          (dELTA, lEN, tRAIL, aT, t128_0) <@ a_32____a_ilen_read_upto16_at (
          buf, offset, dELTA, lEN, tRAIL, cUR, aT);
          w <- (zeroextu256 t128_0);
          (dELTA, lEN, tRAIL, aT, t128_1) <@ a_32____a_ilen_read_upto16_at (
          buf, offset, dELTA, lEN, tRAIL, (cUR + 16), aT);
          w <- (VINSERTI128 w t128_1 (W8.of_int 1));
        }
      }
    }
    return (dELTA, lEN, tRAIL, aT, w);
  }
  proc a_32____a_ilen_read_bcast_upto8_at (buf:W8.t Array32.t, offset:int,
                                           dELTA:int, lEN:int, tRAIL:int,
                                           cUR:int, aT:int) : int * int *
                                                              int * int *
                                                              W256.t = {
    var w256:W256.t;
    var w:W64.t;
    var t128:W128.t;
    if (((((lEN < 0) \/ (aT < cUR)) \/ ((cUR + 8) <= aT)) \/
        ((lEN = 0) /\ (tRAIL = 0)))) {
      w256 <- (set0_256);
    } else {
      if ((8 <= lEN)) {
        w256 <-
        (VPBROADCAST_4u64
        (get64_direct (WArray32.init8 (fun i => buf.[i])) (offset + dELTA)));
        w256 <@ __SHLQ_256 (w256, (aT - cUR));
        dELTA <- (dELTA + ((cUR + 8) - aT));
        lEN <- (lEN - ((cUR + 8) - aT));
        aT <- (cUR + 8);
      } else {
        (dELTA, lEN, tRAIL, aT, w) <@ a_32____a_ilen_read_upto8_at (buf,
        offset, dELTA, lEN, tRAIL, cUR, aT);
        t128 <- (VMOV_64 w);
        w256 <- (VPBROADCAST_4u64 (truncateu64 t128));
      }
    }
    return (dELTA, lEN, tRAIL, aT, w256);
  }
  proc a_32____addstate_avx2 (st:W256.t Array7.t, aT:int, buf:W8.t Array32.t,
                              offset:int, _LEN:int, _TRAILB:int) : W256.t Array7.t *
                                                                   int * int = {
    var dELTA:int;
    var r0:W256.t;
    var r1:W256.t;
    var t64_2:W64.t;
    var t128_1:W128.t;
    var t128_2:W128.t;
    var r3:W256.t;
    var t64_3:W64.t;
    var r4:W256.t;
    var t64_4:W64.t;
    var r5:W256.t;
    var t64_5:W64.t;
    var r6:W256.t;
    var r2:W256.t;
    dELTA <- 0;
    if ((aT < 8)) {
      (dELTA, _LEN, _TRAILB, aT, r0) <@ a_32____a_ilen_read_bcast_upto8_at (
      buf, offset, dELTA, _LEN, _TRAILB, 0, aT);
      st.[0] <- (st.[0] `^` r0);
    } else {
      
    }
    if (((aT < 40) /\ ((0 < _LEN) \/ (_TRAILB <> 0)))) {
      (dELTA, _LEN, _TRAILB, aT, r1) <@ a_32____a_ilen_read_upto32_at (
      buf, offset, dELTA, _LEN, _TRAILB, 8, aT);
      st.[1] <- (st.[1] `^` r1);
    } else {
      
    }
    if (((0 < _LEN) \/ (_TRAILB <> 0))) {
      (dELTA, _LEN, _TRAILB, aT, t64_2) <@ a_32____a_ilen_read_upto8_at (
      buf, offset, dELTA, _LEN, _TRAILB, 40, aT);
      t128_1 <- (VMOV_64 t64_2);
      t128_2 <- (set0_128);
      if (((0 < _LEN) \/ (_TRAILB <> 0))) {
        (dELTA, _LEN, _TRAILB, aT, r3) <@ a_32____a_ilen_read_upto32_at (
        buf, offset, dELTA, _LEN, _TRAILB, 48, aT);
        (dELTA, _LEN, _TRAILB, aT, t64_3) <@ a_32____a_ilen_read_upto8_at (
        buf, offset, dELTA, _LEN, _TRAILB, 80, aT);
        t128_2 <- (VMOV_64 t64_3);
        (dELTA, _LEN, _TRAILB, aT, r4) <@ a_32____a_ilen_read_upto32_at (
        buf, offset, dELTA, _LEN, _TRAILB, 88, aT);
        (dELTA, _LEN, _TRAILB, aT, t64_4) <@ a_32____a_ilen_read_upto8_at (
        buf, offset, dELTA, _LEN, _TRAILB, 120, aT);
        t128_1 <- (VPINSR_2u64 t128_1 t64_4 (W8.of_int 1));
        (dELTA, _LEN, _TRAILB, aT, r5) <@ a_32____a_ilen_read_upto32_at (
        buf, offset, dELTA, _LEN, _TRAILB, 128, aT);
        (dELTA, _LEN, _TRAILB, aT, t64_5) <@ a_32____a_ilen_read_upto8_at (
        buf, offset, dELTA, _LEN, _TRAILB, 160, aT);
        t128_2 <- (VPINSR_2u64 t128_2 t64_5 (W8.of_int 1));
        (dELTA, _LEN, _TRAILB, aT, r6) <@ a_32____a_ilen_read_upto32_at (
        buf, offset, dELTA, _LEN, _TRAILB, 168, aT);
        st <@ __addstate_r3456_avx2 (st, r3, r4, r5, r6);
      } else {
        
      }
      r2 <- (zeroextu256 t128_2);
      r2 <- (VINSERTI128 r2 t128_1 (W8.of_int 1));
      st.[2] <- (st.[2] `^` r2);
    } else {
      
    }
    offset <- (offset + dELTA);
    return (st, aT, offset);
  }
  proc a_32____absorb_avx2 (st:W256.t Array7.t, aT:int, buf:W8.t Array32.t,
                            _TRAILB:int, _RATE8:int) : W256.t Array7.t * int = {
    var _LEN:int;
    var iTERS:int;
    var offset:int;
    var i:int;
    var  _0:int;
    var  _1:int;
    var  _2:int;
    offset <- 0;
    _LEN <- 32;
    if ((_RATE8 <= (aT + _LEN))) {
      (st,  _0, offset) <@ a_32____addstate_avx2 (st, aT, buf, offset,
      (_RATE8 - aT), 0);
      _LEN <- (_LEN - (_RATE8 - aT));
      aT <- 0;
      st <@ _keccakf1600_avx2 (st);
      iTERS <- (_LEN %/ _RATE8);
      i <- 0;
      while ((i < iTERS)) {
        (st,  _1, offset) <@ a_32____addstate_avx2 (st, 0, buf, offset,
        _RATE8, 0);
        st <@ _keccakf1600_avx2 (st);
        i <- (i + 1);
      }
      _LEN <- (_LEN %% _RATE8);
    } else {
      
    }
    (st, aT,  _2) <@ a_32____addstate_avx2 (st, aT, buf, offset, _LEN,
    _TRAILB);
    if ((_TRAILB <> 0)) {
      st <@ __addratebit_avx2 (st, _RATE8);
    } else {
      
    }
    return (st, aT);
  }
  proc a_N____a_ilen_read_upto8_at (buf:W8.t Array32.t, offset:int,
                                    dELTA:int, lEN:int, tRAIL:int, cUR:int,
                                    aT:int) : int * int * int * int * W64.t = {
    var w:W64.t;
    var t16:W64.t;
    var t8:W64.t;
    if (((((lEN < 0) \/ (aT < cUR)) \/ ((cUR + 8) <= aT)) \/
        ((lEN = 0) /\ (tRAIL = 0)))) {
      w <- (W64.of_int 0);
    } else {
      if ((8 <= lEN)) {
        w <-
        (get64_direct (WArray32.init8 (fun i => buf.[i])) (offset + dELTA));
        w <@ __SHLQ (w, (aT - cUR));
        dELTA <- (dELTA + ((cUR + 8) - aT));
        lEN <- (lEN - ((cUR + 8) - aT));
        aT <- (cUR + 8);
      } else {
        if ((4 <= lEN)) {
          w <-
          (zeroextu64
          (get32_direct (WArray32.init8 (fun i => buf.[i])) (offset + dELTA))
          );
          w <@ __SHLQ (w, (aT - cUR));
          dELTA <-
          (dELTA + (((cUR + 8) <= (aT + 4)) ? ((cUR + 8) - aT) : 4));
          lEN <- (lEN - (((cUR + 8) <= (aT + 4)) ? ((cUR + 8) - aT) : 4));
          aT <- (((cUR + 8) <= (aT + 4)) ? (cUR + 8) : (aT + 4));
        } else {
          w <- (W64.of_int 0);
        }
        if (((aT < (cUR + 8)) /\ (2 <= lEN))) {
          t16 <-
          (zeroextu64
          (get16_direct (WArray32.init8 (fun i => buf.[i])) (offset + dELTA))
          );
          dELTA <-
          (dELTA + (((cUR + 8) <= (aT + 2)) ? ((cUR + 8) - aT) : 2));
          lEN <- (lEN - (((cUR + 8) <= (aT + 2)) ? ((cUR + 8) - aT) : 2));
          t16 <@ __SHLQ (t16, (aT - cUR));
          w <- (w `|` t16);
          aT <- (((cUR + 8) <= (aT + 2)) ? (cUR + 8) : (aT + 2));
        } else {
          
        }
        if (((aT < (cUR + 8)) /\ (1 <= lEN))) {
          t8 <-
          (zeroextu64
          (get8_direct (WArray32.init8 (fun i => buf.[i])) (offset + dELTA)));
          dELTA <- (dELTA + 1);
          lEN <- (lEN - 1);
          t8 <@ __SHLQ (t8, (aT - cUR));
          w <- (w `|` t8);
          aT <- (aT + 1);
        } else {
          
        }
        if (((aT < (cUR + 8)) /\ (tRAIL <> 0))) {
          t8 <- (W64.of_int (tRAIL %% 256));
          t8 <- (t8 `<<` (W8.of_int (8 * (aT - cUR))));
          w <- (w `|` t8);
          aT <- (aT + 1);
          tRAIL <- 0;
        } else {
          
        }
      }
    }
    return (dELTA, lEN, tRAIL, aT, w);
  }
  proc a_N____a_ilen_read_upto16_at (buf:W8.t Array32.t, offset:int,
                                     dELTA:int, lEN:int, tRAIL:int, cUR:int,
                                     aT:int) : int * int * int * int * W128.t = {
    var w:W128.t;
    var t64_0:W64.t;
    var t64_1:W64.t;
    if (((((lEN < 0) \/ (aT < cUR)) \/ ((cUR + 16) <= aT)) \/
        ((lEN = 0) /\ (tRAIL = 0)))) {
      w <- (set0_128);
    } else {
      if ((16 <= lEN)) {
        w <-
        (get128_direct (WArray32.init8 (fun i => buf.[i])) (offset + dELTA));
        w <@ __SHLDQ (w, (aT - cUR));
        dELTA <- (dELTA + (16 - (aT - cUR)));
        lEN <- (lEN - (16 - (aT - cUR)));
        aT <- (cUR + 16);
      } else {
        if (((cUR + 8) <= aT)) {
          w <- (set0_128);
          (dELTA, lEN, tRAIL, aT, t64_1) <@ a_N____a_ilen_read_upto8_at (
          buf, offset, dELTA, lEN, tRAIL, (cUR + 8), aT);
          w <- (VPINSR_2u64 w t64_1 (W8.of_int 1));
        } else {
          (dELTA, lEN, tRAIL, aT, t64_0) <@ a_N____a_ilen_read_upto8_at (
          buf, offset, dELTA, lEN, tRAIL, cUR, aT);
          w <- (VMOV_64 t64_0);
          (dELTA, lEN, tRAIL, aT, t64_1) <@ a_N____a_ilen_read_upto8_at (
          buf, offset, dELTA, lEN, tRAIL, (cUR + 8), aT);
          w <- (VPINSR_2u64 w t64_1 (W8.of_int 1));
        }
      }
    }
    return (dELTA, lEN, tRAIL, aT, w);
  }
  proc a_N____a_ilen_read_upto32_at (buf:W8.t Array32.t, offset:int,
                                     dELTA:int, lEN:int, tRAIL:int, cUR:int,
                                     aT:int) : int * int * int * int * W256.t = {
    var w:W256.t;
    var t128_0:W128.t;
    var t128_1:W128.t;
    if (((((lEN < 0) \/ (aT < cUR)) \/ ((cUR + 32) <= aT)) \/
        ((lEN = 0) /\ (tRAIL = 0)))) {
      w <- (set0_256);
    } else {
      if (((aT = cUR) /\ (32 <= lEN))) {
        w <-
        (get256_direct (WArray32.init8 (fun i => buf.[i])) (offset + dELTA));
        dELTA <- (dELTA + 32);
        lEN <- (lEN - 32);
        aT <- (aT + 32);
      } else {
        if (((cUR + 16) <= aT)) {
          w <- (set0_256);
          (dELTA, lEN, tRAIL, aT, t128_1) <@ a_N____a_ilen_read_upto16_at (
          buf, offset, dELTA, lEN, tRAIL, (cUR + 16), aT);
          w <- (VINSERTI128 w t128_1 (W8.of_int 1));
        } else {
          (dELTA, lEN, tRAIL, aT, t128_0) <@ a_N____a_ilen_read_upto16_at (
          buf, offset, dELTA, lEN, tRAIL, cUR, aT);
          w <- (zeroextu256 t128_0);
          (dELTA, lEN, tRAIL, aT, t128_1) <@ a_N____a_ilen_read_upto16_at (
          buf, offset, dELTA, lEN, tRAIL, (cUR + 16), aT);
          w <- (VINSERTI128 w t128_1 (W8.of_int 1));
        }
      }
    }
    return (dELTA, lEN, tRAIL, aT, w);
  }
  proc a_N____a_ilen_read_bcast_upto8_at (buf:W8.t Array32.t, offset:int,
                                          dELTA:int, lEN:int, tRAIL:int,
                                          cUR:int, aT:int) : int * int *
                                                             int * int *
                                                             W256.t = {
    var w256:W256.t;
    var w:W64.t;
    var t128:W128.t;
    if (((((lEN < 0) \/ (aT < cUR)) \/ ((cUR + 8) <= aT)) \/
        ((lEN = 0) /\ (tRAIL = 0)))) {
      w256 <- (set0_256);
    } else {
      if ((8 <= lEN)) {
        w256 <-
        (VPBROADCAST_4u64
        (get64_direct (WArray32.init8 (fun i => buf.[i])) (offset + dELTA)));
        w256 <@ __SHLQ_256 (w256, (aT - cUR));
        dELTA <- (dELTA + ((cUR + 8) - aT));
        lEN <- (lEN - ((cUR + 8) - aT));
        aT <- (cUR + 8);
      } else {
        (dELTA, lEN, tRAIL, aT, w) <@ a_N____a_ilen_read_upto8_at (buf,
        offset, dELTA, lEN, tRAIL, cUR, aT);
        t128 <- (VMOV_64 w);
        w256 <- (VPBROADCAST_4u64 (truncateu64 t128));
      }
    }
    return (dELTA, lEN, tRAIL, aT, w256);
  }
  proc a_N____a_ilen_write_upto8 (buf:W8.t Array32.t, offset:int, dELTA:int,
                                  lEN:int, w:W64.t) : W8.t Array32.t * int *
                                                      int = {
    
    if ((0 < lEN)) {
      if ((8 <= lEN)) {
        buf <-
        (Array32.init
        (WArray32.get8
        (WArray32.set64_direct (WArray32.init8 (fun i => buf.[i]))
        (offset + dELTA) w)));
        dELTA <- (dELTA + 8);
        lEN <- (lEN - 8);
      } else {
        if ((4 <= lEN)) {
          buf <-
          (Array32.init
          (WArray32.get8
          (WArray32.set32_direct (WArray32.init8 (fun i => buf.[i]))
          (offset + dELTA) (truncateu32 w))));
          w <- (w `>>` (W8.of_int 32));
          dELTA <- (dELTA + 4);
          lEN <- (lEN - 4);
        } else {
          
        }
        if ((2 <= lEN)) {
          buf <-
          (Array32.init
          (WArray32.get8
          (WArray32.set16_direct (WArray32.init8 (fun i => buf.[i]))
          (offset + dELTA) (truncateu16 w))));
          w <- (w `>>` (W8.of_int 16));
          dELTA <- (dELTA + 2);
          lEN <- (lEN - 2);
        } else {
          
        }
        if ((1 <= lEN)) {
          buf <-
          (Array32.init
          (WArray32.get8
          (WArray32.set8_direct (WArray32.init8 (fun i => buf.[i]))
          (offset + dELTA) (truncateu8 w))));
          dELTA <- (dELTA + 1);
          lEN <- (lEN - 1);
        } else {
          
        }
      }
    } else {
      
    }
    return (buf, dELTA, lEN);
  }
  proc a_N____a_ilen_write_upto16 (buf:W8.t Array32.t, offset:int, dELTA:int,
                                   lEN:int, w:W128.t) : W8.t Array32.t *
                                                        int * int = {
    var t64:W64.t;
    if ((0 < lEN)) {
      if ((16 <= lEN)) {
        buf <-
        (Array32.init
        (WArray32.get8
        (WArray32.set128_direct (WArray32.init8 (fun i => buf.[i]))
        (offset + dELTA) w)));
        dELTA <- (dELTA + 16);
        lEN <- (lEN - 16);
      } else {
        if ((8 <= lEN)) {
          buf <-
          (Array32.init
          (WArray32.get8
          (WArray32.set64_direct (WArray32.init8 (fun i => buf.[i]))
          (offset + dELTA) (VPEXTR_64 w (W8.of_int 0)))));
          dELTA <- (dELTA + 8);
          lEN <- (lEN - 8);
          t64 <- (VPEXTR_64 w (W8.of_int 1));
        } else {
          t64 <- (VPEXTR_64 w (W8.of_int 0));
        }
        (buf, dELTA, lEN) <@ a_N____a_ilen_write_upto8 (buf, offset, 
        dELTA, lEN, t64);
      }
    } else {
      
    }
    return (buf, dELTA, lEN);
  }
  proc a_N____a_ilen_write_upto32 (buf:W8.t Array32.t, offset:int, dELTA:int,
                                   lEN:int, w:W256.t) : W8.t Array32.t *
                                                        int * int = {
    var t128:W128.t;
    if ((0 < lEN)) {
      if ((32 <= lEN)) {
        buf <-
        (Array32.init
        (WArray32.get8
        (WArray32.set256_direct (WArray32.init8 (fun i => buf.[i]))
        (offset + dELTA) w)));
        dELTA <- (dELTA + 32);
        lEN <- (lEN - 32);
      } else {
        t128 <- (truncateu128 w);
        if ((16 <= lEN)) {
          buf <-
          (Array32.init
          (WArray32.get8
          (WArray32.set128_direct (WArray32.init8 (fun i => buf.[i]))
          (offset + dELTA) t128)));
          dELTA <- (dELTA + 16);
          lEN <- (lEN - 16);
          t128 <- (VEXTRACTI128 w (W8.of_int 1));
        } else {
          
        }
        (buf, dELTA, lEN) <@ a_N____a_ilen_write_upto16 (buf, offset, 
        dELTA, lEN, t128);
      }
    } else {
      
    }
    return (buf, dELTA, lEN);
  }
  proc a_N____addstate_avx2 (st:W256.t Array7.t, aT:int, buf:W8.t Array32.t,
                             offset:int, _LEN:int, _TRAILB:int) : W256.t Array7.t *
                                                                  int * int = {
    var dELTA:int;
    var r0:W256.t;
    var r1:W256.t;
    var t64_2:W64.t;
    var t128_1:W128.t;
    var t128_2:W128.t;
    var r3:W256.t;
    var t64_3:W64.t;
    var r4:W256.t;
    var t64_4:W64.t;
    var r5:W256.t;
    var t64_5:W64.t;
    var r6:W256.t;
    var r2:W256.t;
    dELTA <- 0;
    if ((aT < 8)) {
      (dELTA, _LEN, _TRAILB, aT, r0) <@ a_N____a_ilen_read_bcast_upto8_at (
      buf, offset, dELTA, _LEN, _TRAILB, 0, aT);
      st.[0] <- (st.[0] `^` r0);
    } else {
      
    }
    if (((aT < 40) /\ ((0 < _LEN) \/ (_TRAILB <> 0)))) {
      (dELTA, _LEN, _TRAILB, aT, r1) <@ a_N____a_ilen_read_upto32_at (
      buf, offset, dELTA, _LEN, _TRAILB, 8, aT);
      st.[1] <- (st.[1] `^` r1);
    } else {
      
    }
    if (((0 < _LEN) \/ (_TRAILB <> 0))) {
      (dELTA, _LEN, _TRAILB, aT, t64_2) <@ a_N____a_ilen_read_upto8_at (
      buf, offset, dELTA, _LEN, _TRAILB, 40, aT);
      t128_1 <- (VMOV_64 t64_2);
      t128_2 <- (set0_128);
      if (((0 < _LEN) \/ (_TRAILB <> 0))) {
        (dELTA, _LEN, _TRAILB, aT, r3) <@ a_N____a_ilen_read_upto32_at (
        buf, offset, dELTA, _LEN, _TRAILB, 48, aT);
        (dELTA, _LEN, _TRAILB, aT, t64_3) <@ a_N____a_ilen_read_upto8_at (
        buf, offset, dELTA, _LEN, _TRAILB, 80, aT);
        t128_2 <- (VMOV_64 t64_3);
        (dELTA, _LEN, _TRAILB, aT, r4) <@ a_N____a_ilen_read_upto32_at (
        buf, offset, dELTA, _LEN, _TRAILB, 88, aT);
        (dELTA, _LEN, _TRAILB, aT, t64_4) <@ a_N____a_ilen_read_upto8_at (
        buf, offset, dELTA, _LEN, _TRAILB, 120, aT);
        t128_1 <- (VPINSR_2u64 t128_1 t64_4 (W8.of_int 1));
        (dELTA, _LEN, _TRAILB, aT, r5) <@ a_N____a_ilen_read_upto32_at (
        buf, offset, dELTA, _LEN, _TRAILB, 128, aT);
        (dELTA, _LEN, _TRAILB, aT, t64_5) <@ a_N____a_ilen_read_upto8_at (
        buf, offset, dELTA, _LEN, _TRAILB, 160, aT);
        t128_2 <- (VPINSR_2u64 t128_2 t64_5 (W8.of_int 1));
        (dELTA, _LEN, _TRAILB, aT, r6) <@ a_N____a_ilen_read_upto32_at (
        buf, offset, dELTA, _LEN, _TRAILB, 168, aT);
        st <@ __addstate_r3456_avx2 (st, r3, r4, r5, r6);
      } else {
        
      }
      r2 <- (zeroextu256 t128_2);
      r2 <- (VINSERTI128 r2 t128_1 (W8.of_int 1));
      st.[2] <- (st.[2] `^` r2);
    } else {
      
    }
    offset <- (offset + dELTA);
    return (st, aT, offset);
  }
  proc a_N____absorb_avx2 (st:W256.t Array7.t, aT:int, buf:W8.t Array32.t,
                           _TRAILB:int, _RATE8:int) : W256.t Array7.t * int = {
    var _LEN:int;
    var iTERS:int;
    var offset:int;
    var i:int;
    var  _0:int;
    var  _1:int;
    var  _2:int;
    offset <- 0;
    _LEN <- 32;
    if ((_RATE8 <= (aT + _LEN))) {
      (st,  _0, offset) <@ a_N____addstate_avx2 (st, aT, buf, offset,
      (_RATE8 - aT), 0);
      _LEN <- (_LEN - (_RATE8 - aT));
      aT <- 0;
      st <@ _keccakf1600_avx2 (st);
      iTERS <- (_LEN %/ _RATE8);
      i <- 0;
      while ((i < iTERS)) {
        (st,  _1, offset) <@ a_N____addstate_avx2 (st, 0, buf, offset,
        _RATE8, 0);
        st <@ _keccakf1600_avx2 (st);
        i <- (i + 1);
      }
      _LEN <- (_LEN %% _RATE8);
    } else {
      
    }
    (st, aT,  _2) <@ a_N____addstate_avx2 (st, aT, buf, offset, _LEN,
    _TRAILB);
    if ((_TRAILB <> 0)) {
      st <@ __addratebit_avx2 (st, _RATE8);
    } else {
      
    }
    return (st, aT);
  }
  proc a_N____dumpstate_avx2 (buf:W8.t Array32.t, offset:int, _LEN:int,
                              st:W256.t Array7.t) : W8.t Array32.t * int = {
    var dELTA:int;
    var t128_1:W128.t;
    var t128_0:W128.t;
    var t:W64.t;
    var t256_0:W256.t;
    var t256_1:W256.t;
    var t256_2:W256.t;
    var t256_3:W256.t;
    var t256_4:W256.t;
    var  _0:int;
    dELTA <- 0;
    if ((8 <= _LEN)) {
      (buf, dELTA,  _0) <@ a_N____a_ilen_write_upto32 (buf, offset, dELTA, 8,
      st.[0]);
      _LEN <- (_LEN - 8);
    } else {
      (buf, dELTA, _LEN) <@ a_N____a_ilen_write_upto32 (buf, offset, 
      dELTA, _LEN, st.[0]);
    }
    (buf, dELTA, _LEN) <@ a_N____a_ilen_write_upto32 (buf, offset, dELTA,
    _LEN, st.[1]);
    if ((0 < _LEN)) {
      t128_1 <- (VEXTRACTI128 st.[2] (W8.of_int 1));
      t128_0 <- (truncateu128 st.[2]);
      t <- (VPEXTR_64 t128_1 (W8.of_int 0));
      (buf, dELTA, _LEN) <@ a_N____a_ilen_write_upto8 (buf, offset, dELTA,
      _LEN, t);
      if ((0 < _LEN)) {
        t256_0 <-
        (VPBLEND_8u32 st.[3] st.[4]
        (W8.of_int
        ((0 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((0 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((0 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((0 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((1 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
        ));
        t256_1 <-
        (VPBLEND_8u32 st.[4] st.[3]
        (W8.of_int
        ((0 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((0 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((0 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((0 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((1 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
        ));
        t256_2 <-
        (VPBLEND_8u32 st.[5] st.[6]
        (W8.of_int
        ((0 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((0 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((0 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((0 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((1 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
        ));
        t256_3 <-
        (VPBLEND_8u32 st.[6] st.[5]
        (W8.of_int
        ((0 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((0 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((0 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((0 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((1 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((1 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
        ));
        t256_4 <-
        (VPBLEND_8u32 t256_0 t256_3
        (W8.of_int
        ((1 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((1 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((0 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((0 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((0 %% (2 ^ 1)) +
        ((2 ^ 1) *
        ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
        ));
        (buf, dELTA, _LEN) <@ a_N____a_ilen_write_upto32 (buf, offset, 
        dELTA, _LEN, t256_4);
        if ((0 < _LEN)) {
          t <- (VPEXTR_64 t128_0 (W8.of_int 0));
          (buf, dELTA, _LEN) <@ a_N____a_ilen_write_upto8 (buf, offset,
          dELTA, _LEN, t);
        } else {
          
        }
        if ((0 < _LEN)) {
          t256_4 <-
          (VPBLEND_8u32 t256_3 t256_1
          (W8.of_int
          ((1 %% (2 ^ 1)) +
          ((2 ^ 1) *
          ((1 %% (2 ^ 1)) +
          ((2 ^ 1) *
          ((0 %% (2 ^ 1)) +
          ((2 ^ 1) *
          ((0 %% (2 ^ 1)) +
          ((2 ^ 1) *
          ((0 %% (2 ^ 1)) +
          ((2 ^ 1) *
          ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
          ));
          (buf, dELTA, _LEN) <@ a_N____a_ilen_write_upto32 (buf, offset,
          dELTA, _LEN, t256_4);
        } else {
          
        }
        if ((0 < _LEN)) {
          t <- (VPEXTR_64 t128_1 (W8.of_int 1));
          (buf, dELTA, _LEN) <@ a_N____a_ilen_write_upto8 (buf, offset,
          dELTA, _LEN, t);
        } else {
          
        }
        if ((0 < _LEN)) {
          t256_4 <-
          (VPBLEND_8u32 t256_2 t256_0
          (W8.of_int
          ((1 %% (2 ^ 1)) +
          ((2 ^ 1) *
          ((1 %% (2 ^ 1)) +
          ((2 ^ 1) *
          ((0 %% (2 ^ 1)) +
          ((2 ^ 1) *
          ((0 %% (2 ^ 1)) +
          ((2 ^ 1) *
          ((0 %% (2 ^ 1)) +
          ((2 ^ 1) *
          ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
          ));
          (buf, dELTA, _LEN) <@ a_N____a_ilen_write_upto32 (buf, offset,
          dELTA, _LEN, t256_4);
        } else {
          
        }
        if ((0 < _LEN)) {
          t <- (VPEXTR_64 t128_0 (W8.of_int 1));
          (buf, dELTA, _LEN) <@ a_N____a_ilen_write_upto8 (buf, offset,
          dELTA, _LEN, t);
        } else {
          
        }
        if ((0 < _LEN)) {
          t256_4 <-
          (VPBLEND_8u32 t256_1 t256_2
          (W8.of_int
          ((1 %% (2 ^ 1)) +
          ((2 ^ 1) *
          ((1 %% (2 ^ 1)) +
          ((2 ^ 1) *
          ((0 %% (2 ^ 1)) +
          ((2 ^ 1) *
          ((0 %% (2 ^ 1)) +
          ((2 ^ 1) *
          ((0 %% (2 ^ 1)) +
          ((2 ^ 1) *
          ((0 %% (2 ^ 1)) + ((2 ^ 1) * ((1 %% (2 ^ 1)) + ((2 ^ 1) * 1))))))))))))))
          ));
          (buf, dELTA, _LEN) <@ a_N____a_ilen_write_upto32 (buf, offset,
          dELTA, _LEN, t256_4);
        } else {
          
        }
      } else {
        
      }
    } else {
      
    }
    offset <- (offset + dELTA);
    return (buf, offset);
  }
  proc a_N____squeeze_avx2 (st:W256.t Array7.t, buf:W8.t Array32.t,
                            _RATE8:int) : W256.t Array7.t * W8.t Array32.t = {
    var _LEN:int;
    var iTERS:int;
    var lO:int;
    var offset:int;
    var i:int;
    offset <- 0;
    _LEN <- 32;
    iTERS <- (_LEN %/ _RATE8);
    lO <- (_LEN %% _RATE8);
    i <- 0;
    while ((i < iTERS)) {
      st <@ _keccakf1600_avx2 (st);
      (buf, offset) <@ a_N____dumpstate_avx2 (buf, offset, _RATE8, st);
      i <- (i + 1);
    }
    if ((0 < lO)) {
      st <@ _keccakf1600_avx2 (st);
      (buf, offset) <@ a_N____dumpstate_avx2 (buf, offset, lO, st);
    } else {
      
    }
    return (st, buf);
  }
  proc a_LENN____a_ilen_read_upto8_at (buf:W8.t Array2144.t, offset:int,
                                       dELTA:int, lEN:int, tRAIL:int,
                                       cUR:int, aT:int) : int * int * int *
                                                          int * W64.t = {
    var w:W64.t;
    var t16:W64.t;
    var t8:W64.t;
    if (((((lEN < 0) \/ (aT < cUR)) \/ ((cUR + 8) <= aT)) \/
        ((lEN = 0) /\ (tRAIL = 0)))) {
      w <- (W64.of_int 0);
    } else {
      if ((8 <= lEN)) {
        w <-
        (get64_direct (WArray2144.init8 (fun i => buf.[i])) (offset + dELTA));
        w <@ __SHLQ (w, (aT - cUR));
        dELTA <- (dELTA + ((cUR + 8) - aT));
        lEN <- (lEN - ((cUR + 8) - aT));
        aT <- (cUR + 8);
      } else {
        if ((4 <= lEN)) {
          w <-
          (zeroextu64
          (get32_direct (WArray2144.init8 (fun i => buf.[i]))
          (offset + dELTA)));
          w <@ __SHLQ (w, (aT - cUR));
          dELTA <-
          (dELTA + (((cUR + 8) <= (aT + 4)) ? ((cUR + 8) - aT) : 4));
          lEN <- (lEN - (((cUR + 8) <= (aT + 4)) ? ((cUR + 8) - aT) : 4));
          aT <- (((cUR + 8) <= (aT + 4)) ? (cUR + 8) : (aT + 4));
        } else {
          w <- (W64.of_int 0);
        }
        if (((aT < (cUR + 8)) /\ (2 <= lEN))) {
          t16 <-
          (zeroextu64
          (get16_direct (WArray2144.init8 (fun i => buf.[i]))
          (offset + dELTA)));
          dELTA <-
          (dELTA + (((cUR + 8) <= (aT + 2)) ? ((cUR + 8) - aT) : 2));
          lEN <- (lEN - (((cUR + 8) <= (aT + 2)) ? ((cUR + 8) - aT) : 2));
          t16 <@ __SHLQ (t16, (aT - cUR));
          w <- (w `|` t16);
          aT <- (((cUR + 8) <= (aT + 2)) ? (cUR + 8) : (aT + 2));
        } else {
          
        }
        if (((aT < (cUR + 8)) /\ (1 <= lEN))) {
          t8 <-
          (zeroextu64
          (get8_direct (WArray2144.init8 (fun i => buf.[i])) (offset + dELTA)
          ));
          dELTA <- (dELTA + 1);
          lEN <- (lEN - 1);
          t8 <@ __SHLQ (t8, (aT - cUR));
          w <- (w `|` t8);
          aT <- (aT + 1);
        } else {
          
        }
        if (((aT < (cUR + 8)) /\ (tRAIL <> 0))) {
          t8 <- (W64.of_int (tRAIL %% 256));
          t8 <- (t8 `<<` (W8.of_int (8 * (aT - cUR))));
          w <- (w `|` t8);
          aT <- (aT + 1);
          tRAIL <- 0;
        } else {
          
        }
      }
    }
    return (dELTA, lEN, tRAIL, aT, w);
  }
  proc a_LENN____a_ilen_read_upto16_at (buf:W8.t Array2144.t, offset:int,
                                        dELTA:int, lEN:int, tRAIL:int,
                                        cUR:int, aT:int) : int * int * int *
                                                           int * W128.t = {
    var w:W128.t;
    var t64_0:W64.t;
    var t64_1:W64.t;
    if (((((lEN < 0) \/ (aT < cUR)) \/ ((cUR + 16) <= aT)) \/
        ((lEN = 0) /\ (tRAIL = 0)))) {
      w <- (set0_128);
    } else {
      if ((16 <= lEN)) {
        w <-
        (get128_direct (WArray2144.init8 (fun i => buf.[i])) (offset + dELTA)
        );
        w <@ __SHLDQ (w, (aT - cUR));
        dELTA <- (dELTA + (16 - (aT - cUR)));
        lEN <- (lEN - (16 - (aT - cUR)));
        aT <- (cUR + 16);
      } else {
        if (((cUR + 8) <= aT)) {
          w <- (set0_128);
          (dELTA, lEN, tRAIL, aT, t64_1) <@ a_LENN____a_ilen_read_upto8_at (
          buf, offset, dELTA, lEN, tRAIL, (cUR + 8), aT);
          w <- (VPINSR_2u64 w t64_1 (W8.of_int 1));
        } else {
          (dELTA, lEN, tRAIL, aT, t64_0) <@ a_LENN____a_ilen_read_upto8_at (
          buf, offset, dELTA, lEN, tRAIL, cUR, aT);
          w <- (VMOV_64 t64_0);
          (dELTA, lEN, tRAIL, aT, t64_1) <@ a_LENN____a_ilen_read_upto8_at (
          buf, offset, dELTA, lEN, tRAIL, (cUR + 8), aT);
          w <- (VPINSR_2u64 w t64_1 (W8.of_int 1));
        }
      }
    }
    return (dELTA, lEN, tRAIL, aT, w);
  }
  proc a_LENN____a_ilen_read_upto32_at (buf:W8.t Array2144.t, offset:int,
                                        dELTA:int, lEN:int, tRAIL:int,
                                        cUR:int, aT:int) : int * int * int *
                                                           int * W256.t = {
    var w:W256.t;
    var t128_0:W128.t;
    var t128_1:W128.t;
    if (((((lEN < 0) \/ (aT < cUR)) \/ ((cUR + 32) <= aT)) \/
        ((lEN = 0) /\ (tRAIL = 0)))) {
      w <- (set0_256);
    } else {
      if (((aT = cUR) /\ (32 <= lEN))) {
        w <-
        (get256_direct (WArray2144.init8 (fun i => buf.[i])) (offset + dELTA)
        );
        dELTA <- (dELTA + 32);
        lEN <- (lEN - 32);
        aT <- (aT + 32);
      } else {
        if (((cUR + 16) <= aT)) {
          w <- (set0_256);
          (dELTA, lEN, tRAIL, aT, t128_1) <@ a_LENN____a_ilen_read_upto16_at (
          buf, offset, dELTA, lEN, tRAIL, (cUR + 16), aT);
          w <- (VINSERTI128 w t128_1 (W8.of_int 1));
        } else {
          (dELTA, lEN, tRAIL, aT, t128_0) <@ a_LENN____a_ilen_read_upto16_at (
          buf, offset, dELTA, lEN, tRAIL, cUR, aT);
          w <- (zeroextu256 t128_0);
          (dELTA, lEN, tRAIL, aT, t128_1) <@ a_LENN____a_ilen_read_upto16_at (
          buf, offset, dELTA, lEN, tRAIL, (cUR + 16), aT);
          w <- (VINSERTI128 w t128_1 (W8.of_int 1));
        }
      }
    }
    return (dELTA, lEN, tRAIL, aT, w);
  }
  proc a_LENN____a_ilen_read_bcast_upto8_at (buf:W8.t Array2144.t,
                                             offset:int, dELTA:int, lEN:int,
                                             tRAIL:int, cUR:int, aT:int) : 
  int * int * int * int * W256.t = {
    var w256:W256.t;
    var w:W64.t;
    var t128:W128.t;
    if (((((lEN < 0) \/ (aT < cUR)) \/ ((cUR + 8) <= aT)) \/
        ((lEN = 0) /\ (tRAIL = 0)))) {
      w256 <- (set0_256);
    } else {
      if ((8 <= lEN)) {
        w256 <-
        (VPBROADCAST_4u64
        (get64_direct (WArray2144.init8 (fun i => buf.[i])) (offset + dELTA))
        );
        w256 <@ __SHLQ_256 (w256, (aT - cUR));
        dELTA <- (dELTA + ((cUR + 8) - aT));
        lEN <- (lEN - ((cUR + 8) - aT));
        aT <- (cUR + 8);
      } else {
        (dELTA, lEN, tRAIL, aT, w) <@ a_LENN____a_ilen_read_upto8_at (
        buf, offset, dELTA, lEN, tRAIL, cUR, aT);
        t128 <- (VMOV_64 w);
        w256 <- (VPBROADCAST_4u64 (truncateu64 t128));
      }
    }
    return (dELTA, lEN, tRAIL, aT, w256);
  }
  proc a_LENN____addstate_avx2 (st:W256.t Array7.t, aT:int,
                                buf:W8.t Array2144.t, offset:int, _LEN:int,
                                _TRAILB:int) : W256.t Array7.t * int * int = {
    var dELTA:int;
    var r0:W256.t;
    var r1:W256.t;
    var t64_2:W64.t;
    var t128_1:W128.t;
    var t128_2:W128.t;
    var r3:W256.t;
    var t64_3:W64.t;
    var r4:W256.t;
    var t64_4:W64.t;
    var r5:W256.t;
    var t64_5:W64.t;
    var r6:W256.t;
    var r2:W256.t;
    dELTA <- 0;
    if ((aT < 8)) {
      (dELTA, _LEN, _TRAILB, aT, r0) <@ a_LENN____a_ilen_read_bcast_upto8_at (
      buf, offset, dELTA, _LEN, _TRAILB, 0, aT);
      st.[0] <- (st.[0] `^` r0);
    } else {
      
    }
    if (((aT < 40) /\ ((0 < _LEN) \/ (_TRAILB <> 0)))) {
      (dELTA, _LEN, _TRAILB, aT, r1) <@ a_LENN____a_ilen_read_upto32_at (
      buf, offset, dELTA, _LEN, _TRAILB, 8, aT);
      st.[1] <- (st.[1] `^` r1);
    } else {
      
    }
    if (((0 < _LEN) \/ (_TRAILB <> 0))) {
      (dELTA, _LEN, _TRAILB, aT, t64_2) <@ a_LENN____a_ilen_read_upto8_at (
      buf, offset, dELTA, _LEN, _TRAILB, 40, aT);
      t128_1 <- (VMOV_64 t64_2);
      t128_2 <- (set0_128);
      if (((0 < _LEN) \/ (_TRAILB <> 0))) {
        (dELTA, _LEN, _TRAILB, aT, r3) <@ a_LENN____a_ilen_read_upto32_at (
        buf, offset, dELTA, _LEN, _TRAILB, 48, aT);
        (dELTA, _LEN, _TRAILB, aT, t64_3) <@ a_LENN____a_ilen_read_upto8_at (
        buf, offset, dELTA, _LEN, _TRAILB, 80, aT);
        t128_2 <- (VMOV_64 t64_3);
        (dELTA, _LEN, _TRAILB, aT, r4) <@ a_LENN____a_ilen_read_upto32_at (
        buf, offset, dELTA, _LEN, _TRAILB, 88, aT);
        (dELTA, _LEN, _TRAILB, aT, t64_4) <@ a_LENN____a_ilen_read_upto8_at (
        buf, offset, dELTA, _LEN, _TRAILB, 120, aT);
        t128_1 <- (VPINSR_2u64 t128_1 t64_4 (W8.of_int 1));
        (dELTA, _LEN, _TRAILB, aT, r5) <@ a_LENN____a_ilen_read_upto32_at (
        buf, offset, dELTA, _LEN, _TRAILB, 128, aT);
        (dELTA, _LEN, _TRAILB, aT, t64_5) <@ a_LENN____a_ilen_read_upto8_at (
        buf, offset, dELTA, _LEN, _TRAILB, 160, aT);
        t128_2 <- (VPINSR_2u64 t128_2 t64_5 (W8.of_int 1));
        (dELTA, _LEN, _TRAILB, aT, r6) <@ a_LENN____a_ilen_read_upto32_at (
        buf, offset, dELTA, _LEN, _TRAILB, 168, aT);
        st <@ __addstate_r3456_avx2 (st, r3, r4, r5, r6);
      } else {
        
      }
      r2 <- (zeroextu256 t128_2);
      r2 <- (VINSERTI128 r2 t128_1 (W8.of_int 1));
      st.[2] <- (st.[2] `^` r2);
    } else {
      
    }
    offset <- (offset + dELTA);
    return (st, aT, offset);
  }
  proc a_LENN____absorb_avx2 (st:W256.t Array7.t, aT:int,
                              buf:W8.t Array2144.t, _TRAILB:int, _RATE8:int) : 
  W256.t Array7.t * int = {
    var _LEN:int;
    var iTERS:int;
    var offset:int;
    var i:int;
    var  _0:int;
    var  _1:int;
    var  _2:int;
    offset <- 0;
    _LEN <- (67 * 32);
    if ((_RATE8 <= (aT + _LEN))) {
      (st,  _0, offset) <@ a_LENN____addstate_avx2 (st, aT, buf, offset,
      (_RATE8 - aT), 0);
      _LEN <- (_LEN - (_RATE8 - aT));
      aT <- 0;
      st <@ _keccakf1600_avx2 (st);
      iTERS <- (_LEN %/ _RATE8);
      i <- 0;
      while ((i < iTERS)) {
        (st,  _1, offset) <@ a_LENN____addstate_avx2 (st, 0, buf, offset,
        _RATE8, 0);
        st <@ _keccakf1600_avx2 (st);
        i <- (i + 1);
      }
      _LEN <- (_LEN %% _RATE8);
    } else {
      
    }
    (st, aT,  _2) <@ a_LENN____addstate_avx2 (st, aT, buf, offset, _LEN,
    _TRAILB);
    if ((_TRAILB <> 0)) {
      st <@ __addratebit_avx2 (st, _RATE8);
    } else {
      
    }
    return (st, aT);
  }
  proc a_KN____a_ilen_read_upto8_at (buf:W8.t Array704.t, offset:int,
                                     dELTA:int, lEN:int, tRAIL:int, cUR:int,
                                     aT:int) : int * int * int * int * W64.t = {
    var w:W64.t;
    var t16:W64.t;
    var t8:W64.t;
    if (((((lEN < 0) \/ (aT < cUR)) \/ ((cUR + 8) <= aT)) \/
        ((lEN = 0) /\ (tRAIL = 0)))) {
      w <- (W64.of_int 0);
    } else {
      if ((8 <= lEN)) {
        w <-
        (get64_direct (WArray704.init8 (fun i => buf.[i])) (offset + dELTA));
        w <@ __SHLQ (w, (aT - cUR));
        dELTA <- (dELTA + ((cUR + 8) - aT));
        lEN <- (lEN - ((cUR + 8) - aT));
        aT <- (cUR + 8);
      } else {
        if ((4 <= lEN)) {
          w <-
          (zeroextu64
          (get32_direct (WArray704.init8 (fun i => buf.[i])) (offset + dELTA)
          ));
          w <@ __SHLQ (w, (aT - cUR));
          dELTA <-
          (dELTA + (((cUR + 8) <= (aT + 4)) ? ((cUR + 8) - aT) : 4));
          lEN <- (lEN - (((cUR + 8) <= (aT + 4)) ? ((cUR + 8) - aT) : 4));
          aT <- (((cUR + 8) <= (aT + 4)) ? (cUR + 8) : (aT + 4));
        } else {
          w <- (W64.of_int 0);
        }
        if (((aT < (cUR + 8)) /\ (2 <= lEN))) {
          t16 <-
          (zeroextu64
          (get16_direct (WArray704.init8 (fun i => buf.[i])) (offset + dELTA)
          ));
          dELTA <-
          (dELTA + (((cUR + 8) <= (aT + 2)) ? ((cUR + 8) - aT) : 2));
          lEN <- (lEN - (((cUR + 8) <= (aT + 2)) ? ((cUR + 8) - aT) : 2));
          t16 <@ __SHLQ (t16, (aT - cUR));
          w <- (w `|` t16);
          aT <- (((cUR + 8) <= (aT + 2)) ? (cUR + 8) : (aT + 2));
        } else {
          
        }
        if (((aT < (cUR + 8)) /\ (1 <= lEN))) {
          t8 <-
          (zeroextu64
          (get8_direct (WArray704.init8 (fun i => buf.[i])) (offset + dELTA))
          );
          dELTA <- (dELTA + 1);
          lEN <- (lEN - 1);
          t8 <@ __SHLQ (t8, (aT - cUR));
          w <- (w `|` t8);
          aT <- (aT + 1);
        } else {
          
        }
        if (((aT < (cUR + 8)) /\ (tRAIL <> 0))) {
          t8 <- (W64.of_int (tRAIL %% 256));
          t8 <- (t8 `<<` (W8.of_int (8 * (aT - cUR))));
          w <- (w `|` t8);
          aT <- (aT + 1);
          tRAIL <- 0;
        } else {
          
        }
      }
    }
    return (dELTA, lEN, tRAIL, aT, w);
  }
  proc a_KN____a_ilen_read_upto16_at (buf:W8.t Array704.t, offset:int,
                                      dELTA:int, lEN:int, tRAIL:int, cUR:int,
                                      aT:int) : int * int * int * int *
                                                W128.t = {
    var w:W128.t;
    var t64_0:W64.t;
    var t64_1:W64.t;
    if (((((lEN < 0) \/ (aT < cUR)) \/ ((cUR + 16) <= aT)) \/
        ((lEN = 0) /\ (tRAIL = 0)))) {
      w <- (set0_128);
    } else {
      if ((16 <= lEN)) {
        w <-
        (get128_direct (WArray704.init8 (fun i => buf.[i])) (offset + dELTA));
        w <@ __SHLDQ (w, (aT - cUR));
        dELTA <- (dELTA + (16 - (aT - cUR)));
        lEN <- (lEN - (16 - (aT - cUR)));
        aT <- (cUR + 16);
      } else {
        if (((cUR + 8) <= aT)) {
          w <- (set0_128);
          (dELTA, lEN, tRAIL, aT, t64_1) <@ a_KN____a_ilen_read_upto8_at (
          buf, offset, dELTA, lEN, tRAIL, (cUR + 8), aT);
          w <- (VPINSR_2u64 w t64_1 (W8.of_int 1));
        } else {
          (dELTA, lEN, tRAIL, aT, t64_0) <@ a_KN____a_ilen_read_upto8_at (
          buf, offset, dELTA, lEN, tRAIL, cUR, aT);
          w <- (VMOV_64 t64_0);
          (dELTA, lEN, tRAIL, aT, t64_1) <@ a_KN____a_ilen_read_upto8_at (
          buf, offset, dELTA, lEN, tRAIL, (cUR + 8), aT);
          w <- (VPINSR_2u64 w t64_1 (W8.of_int 1));
        }
      }
    }
    return (dELTA, lEN, tRAIL, aT, w);
  }
  proc a_KN____a_ilen_read_upto32_at (buf:W8.t Array704.t, offset:int,
                                      dELTA:int, lEN:int, tRAIL:int, cUR:int,
                                      aT:int) : int * int * int * int *
                                                W256.t = {
    var w:W256.t;
    var t128_0:W128.t;
    var t128_1:W128.t;
    if (((((lEN < 0) \/ (aT < cUR)) \/ ((cUR + 32) <= aT)) \/
        ((lEN = 0) /\ (tRAIL = 0)))) {
      w <- (set0_256);
    } else {
      if (((aT = cUR) /\ (32 <= lEN))) {
        w <-
        (get256_direct (WArray704.init8 (fun i => buf.[i])) (offset + dELTA));
        dELTA <- (dELTA + 32);
        lEN <- (lEN - 32);
        aT <- (aT + 32);
      } else {
        if (((cUR + 16) <= aT)) {
          w <- (set0_256);
          (dELTA, lEN, tRAIL, aT, t128_1) <@ a_KN____a_ilen_read_upto16_at (
          buf, offset, dELTA, lEN, tRAIL, (cUR + 16), aT);
          w <- (VINSERTI128 w t128_1 (W8.of_int 1));
        } else {
          (dELTA, lEN, tRAIL, aT, t128_0) <@ a_KN____a_ilen_read_upto16_at (
          buf, offset, dELTA, lEN, tRAIL, cUR, aT);
          w <- (zeroextu256 t128_0);
          (dELTA, lEN, tRAIL, aT, t128_1) <@ a_KN____a_ilen_read_upto16_at (
          buf, offset, dELTA, lEN, tRAIL, (cUR + 16), aT);
          w <- (VINSERTI128 w t128_1 (W8.of_int 1));
        }
      }
    }
    return (dELTA, lEN, tRAIL, aT, w);
  }
  proc a_KN____a_ilen_read_bcast_upto8_at (buf:W8.t Array704.t, offset:int,
                                           dELTA:int, lEN:int, tRAIL:int,
                                           cUR:int, aT:int) : int * int *
                                                              int * int *
                                                              W256.t = {
    var w256:W256.t;
    var w:W64.t;
    var t128:W128.t;
    if (((((lEN < 0) \/ (aT < cUR)) \/ ((cUR + 8) <= aT)) \/
        ((lEN = 0) /\ (tRAIL = 0)))) {
      w256 <- (set0_256);
    } else {
      if ((8 <= lEN)) {
        w256 <-
        (VPBROADCAST_4u64
        (get64_direct (WArray704.init8 (fun i => buf.[i])) (offset + dELTA)));
        w256 <@ __SHLQ_256 (w256, (aT - cUR));
        dELTA <- (dELTA + ((cUR + 8) - aT));
        lEN <- (lEN - ((cUR + 8) - aT));
        aT <- (cUR + 8);
      } else {
        (dELTA, lEN, tRAIL, aT, w) <@ a_KN____a_ilen_read_upto8_at (buf,
        offset, dELTA, lEN, tRAIL, cUR, aT);
        t128 <- (VMOV_64 w);
        w256 <- (VPBROADCAST_4u64 (truncateu64 t128));
      }
    }
    return (dELTA, lEN, tRAIL, aT, w256);
  }
  proc a_KN____addstate_avx2 (st:W256.t Array7.t, aT:int,
                              buf:W8.t Array704.t, offset:int, _LEN:int,
                              _TRAILB:int) : W256.t Array7.t * int * int = {
    var dELTA:int;
    var r0:W256.t;
    var r1:W256.t;
    var t64_2:W64.t;
    var t128_1:W128.t;
    var t128_2:W128.t;
    var r3:W256.t;
    var t64_3:W64.t;
    var r4:W256.t;
    var t64_4:W64.t;
    var r5:W256.t;
    var t64_5:W64.t;
    var r6:W256.t;
    var r2:W256.t;
    dELTA <- 0;
    if ((aT < 8)) {
      (dELTA, _LEN, _TRAILB, aT, r0) <@ a_KN____a_ilen_read_bcast_upto8_at (
      buf, offset, dELTA, _LEN, _TRAILB, 0, aT);
      st.[0] <- (st.[0] `^` r0);
    } else {
      
    }
    if (((aT < 40) /\ ((0 < _LEN) \/ (_TRAILB <> 0)))) {
      (dELTA, _LEN, _TRAILB, aT, r1) <@ a_KN____a_ilen_read_upto32_at (
      buf, offset, dELTA, _LEN, _TRAILB, 8, aT);
      st.[1] <- (st.[1] `^` r1);
    } else {
      
    }
    if (((0 < _LEN) \/ (_TRAILB <> 0))) {
      (dELTA, _LEN, _TRAILB, aT, t64_2) <@ a_KN____a_ilen_read_upto8_at (
      buf, offset, dELTA, _LEN, _TRAILB, 40, aT);
      t128_1 <- (VMOV_64 t64_2);
      t128_2 <- (set0_128);
      if (((0 < _LEN) \/ (_TRAILB <> 0))) {
        (dELTA, _LEN, _TRAILB, aT, r3) <@ a_KN____a_ilen_read_upto32_at (
        buf, offset, dELTA, _LEN, _TRAILB, 48, aT);
        (dELTA, _LEN, _TRAILB, aT, t64_3) <@ a_KN____a_ilen_read_upto8_at (
        buf, offset, dELTA, _LEN, _TRAILB, 80, aT);
        t128_2 <- (VMOV_64 t64_3);
        (dELTA, _LEN, _TRAILB, aT, r4) <@ a_KN____a_ilen_read_upto32_at (
        buf, offset, dELTA, _LEN, _TRAILB, 88, aT);
        (dELTA, _LEN, _TRAILB, aT, t64_4) <@ a_KN____a_ilen_read_upto8_at (
        buf, offset, dELTA, _LEN, _TRAILB, 120, aT);
        t128_1 <- (VPINSR_2u64 t128_1 t64_4 (W8.of_int 1));
        (dELTA, _LEN, _TRAILB, aT, r5) <@ a_KN____a_ilen_read_upto32_at (
        buf, offset, dELTA, _LEN, _TRAILB, 128, aT);
        (dELTA, _LEN, _TRAILB, aT, t64_5) <@ a_KN____a_ilen_read_upto8_at (
        buf, offset, dELTA, _LEN, _TRAILB, 160, aT);
        t128_2 <- (VPINSR_2u64 t128_2 t64_5 (W8.of_int 1));
        (dELTA, _LEN, _TRAILB, aT, r6) <@ a_KN____a_ilen_read_upto32_at (
        buf, offset, dELTA, _LEN, _TRAILB, 168, aT);
        st <@ __addstate_r3456_avx2 (st, r3, r4, r5, r6);
      } else {
        
      }
      r2 <- (zeroextu256 t128_2);
      r2 <- (VINSERTI128 r2 t128_1 (W8.of_int 1));
      st.[2] <- (st.[2] `^` r2);
    } else {
      
    }
    offset <- (offset + dELTA);
    return (st, aT, offset);
  }
  proc a_KN____absorb_avx2 (st:W256.t Array7.t, aT:int, buf:W8.t Array704.t,
                            _TRAILB:int, _RATE8:int) : W256.t Array7.t * int = {
    var _LEN:int;
    var iTERS:int;
    var offset:int;
    var i:int;
    var  _0:int;
    var  _1:int;
    var  _2:int;
    offset <- 0;
    _LEN <- (22 * 32);
    if ((_RATE8 <= (aT + _LEN))) {
      (st,  _0, offset) <@ a_KN____addstate_avx2 (st, aT, buf, offset,
      (_RATE8 - aT), 0);
      _LEN <- (_LEN - (_RATE8 - aT));
      aT <- 0;
      st <@ _keccakf1600_avx2 (st);
      iTERS <- (_LEN %/ _RATE8);
      i <- 0;
      while ((i < iTERS)) {
        (st,  _1, offset) <@ a_KN____addstate_avx2 (st, 0, buf, offset,
        _RATE8, 0);
        st <@ _keccakf1600_avx2 (st);
        i <- (i + 1);
      }
      _LEN <- (_LEN %% _RATE8);
    } else {
      
    }
    (st, aT,  _2) <@ a_KN____addstate_avx2 (st, aT, buf, offset, _LEN,
    _TRAILB);
    if ((_TRAILB <> 0)) {
      st <@ __addratebit_avx2 (st, _RATE8);
    } else {
      
    }
    return (st, aT);
  }
  proc __shake256_consider_permute (state:W64.t Array25.t, offset:W64.t) : 
  W64.t Array25.t * W64.t = {
    
    if (((W64.of_int 136) \ule offset)) {
      state <@ _keccakf1600 (state);
      offset <- (W64.of_int 0);
    } else {
      
    }
    return (state, offset);
  }
  proc h_msg (out:W8.t Array47.t, r:W8.t Array32.t, pkseed:W8.t Array32.t,
              pkroot:W8.t Array32.t, ctx_ptr:W64.t, ctx_len:W64.t,
              msg_ptr:W64.t, msg_len:W64.t) : W8.t Array47.t = {
    var state:W64.t Array25.t;
    var copied_32_bytes:W256.t;
    var state_offset:W64.t;
    var i:int;
    var copied_16_bytes:W128.t;
    var ctx_offset:W64.t;
    var byte:W8.t;
    var msg_offset:W64.t;
    var  _0:W64.t;
    var  _1:W64.t;
    var  _2:W64.t;
    var  _3:W64.t;
    var  _4:W64.t;
    state <- witness;
    (* Erased call to spill *)
    (* Erased call to spill *)
    state <@ __state_init (state);
    if ((32 = 16)) {
      copied_16_bytes <- (get128 (WArray32.init8 (fun i_0 => r.[i_0])) 0);
      state <-
      (Array25.init
      (WArray200.get64
      (WArray200.set128_direct (WArray200.init64 (fun i_0 => state.[i_0])) 0
      copied_16_bytes)));
      copied_16_bytes <-
      (get128 (WArray32.init8 (fun i_0 => pkseed.[i_0])) 0);
      state <-
      (Array25.init
      (WArray200.get64
      (WArray200.set128_direct (WArray200.init64 (fun i_0 => state.[i_0])) 16
      copied_16_bytes)));
      copied_16_bytes <-
      (get128 (WArray32.init8 (fun i_0 => pkroot.[i_0])) 0);
      state <-
      (Array25.init
      (WArray200.get64
      (WArray200.set128_direct (WArray200.init64 (fun i_0 => state.[i_0])) 32
      copied_16_bytes)));
      state <-
      (Array25.init
      (WArray200.get64
      (WArray200.set8_direct (WArray200.init64 (fun i_0 => state.[i_0])) 48
      (W8.of_int 0))));
      state <-
      (Array25.init
      (WArray200.get64
      (WArray200.set8_direct (WArray200.init64 (fun i_0 => state.[i_0])) 49
      (truncateu8 ctx_len))));
      state_offset <- (W64.of_int 50);
    } else {
      if ((32 = 24)) {
        i <- 0;
        while ((i < 24)) {
          state <-
          (Array25.init
          (WArray200.get64
          (WArray200.set8 (WArray200.init64 (fun i_0 => state.[i_0])) 
          (i + 0) r.[i])));
          i <- (i + 1);
        }
        i <- 0;
        while ((i < 24)) {
          state <-
          (Array25.init
          (WArray200.get64
          (WArray200.set8 (WArray200.init64 (fun i_0 => state.[i_0]))
          (i + 24) pkseed.[i])));
          i <- (i + 1);
        }
        i <- 0;
        while ((i < 24)) {
          state <-
          (Array25.init
          (WArray200.get64
          (WArray200.set8 (WArray200.init64 (fun i_0 => state.[i_0]))
          (i + 48) pkroot.[i])));
          i <- (i + 1);
        }
        state <-
        (Array25.init
        (WArray200.get64
        (WArray200.set8_direct (WArray200.init64 (fun i_0 => state.[i_0])) 72
        (W8.of_int 0))));
        state <-
        (Array25.init
        (WArray200.get64
        (WArray200.set8_direct (WArray200.init64 (fun i_0 => state.[i_0])) 73
        (truncateu8 ctx_len))));
        state_offset <- (W64.of_int 74);
      } else {
        if ((32 = 32)) {
          copied_32_bytes <-
          (get256 (WArray32.init8 (fun i_0 => r.[i_0])) 0);
          state <-
          (Array25.init
          (WArray200.get64
          (WArray200.set256_direct
          (WArray200.init64 (fun i_0 => state.[i_0])) 0 copied_32_bytes)));
          copied_32_bytes <-
          (get256 (WArray32.init8 (fun i_0 => pkseed.[i_0])) 0);
          state <-
          (Array25.init
          (WArray200.get64
          (WArray200.set256_direct
          (WArray200.init64 (fun i_0 => state.[i_0])) 32 copied_32_bytes)));
          copied_32_bytes <-
          (get256 (WArray32.init8 (fun i_0 => pkroot.[i_0])) 0);
          state <-
          (Array25.init
          (WArray200.get64
          (WArray200.set256_direct
          (WArray200.init64 (fun i_0 => state.[i_0])) 64 copied_32_bytes)));
          state <-
          (Array25.init
          (WArray200.get64
          (WArray200.set8_direct (WArray200.init64 (fun i_0 => state.[i_0]))
          96 (W8.of_int 0))));
          state <-
          (Array25.init
          (WArray200.get64
          (WArray200.set8_direct (WArray200.init64 (fun i_0 => state.[i_0]))
          97 (truncateu8 ctx_len))));
          state_offset <- (W64.of_int 98);
        } else {
          
        }
      }
    }
    ctx_offset <- (W64.of_int 0);
    (* Erased call to unspill *)
     _0 <- (init_msf);
    while ((ctx_offset \ult ctx_len)) {
      if (((W64.of_int 136) \ule state_offset)) {
        (* Erased call to spill *)
        state <@ _keccakf1600 (state);
        (* Erased call to unspill *)
         _1 <- (init_msf);
        state_offset <- (W64.of_int 0);
      } else {
        
      }
      byte <- (loadW8 Glob.mem (W64.to_uint (ctx_ptr + ctx_offset)));
      ctx_offset <- (ctx_offset + (W64.of_int 1));
      state <-
      (Array25.init
      (WArray200.get64
      (WArray200.set8 (WArray200.init64 (fun i_0 => state.[i_0]))
      (W64.to_uint state_offset)
      ((get8 (WArray200.init64 (fun i_0 => state.[i_0]))
       (W64.to_uint state_offset)) `^`
      byte))));
      state_offset <- (state_offset + (W64.of_int 1));
    }
    msg_offset <- (W64.of_int 0);
    (* Erased call to unspill *)
     _2 <- (init_msf);
    while ((msg_offset \ult msg_len)) {
      if (((W64.of_int 136) \ule state_offset)) {
        (* Erased call to spill *)
        state <@ _keccakf1600 (state);
        (* Erased call to unspill *)
         _3 <- (init_msf);
        state_offset <- (W64.of_int 0);
      } else {
        
      }
      byte <- (loadW8 Glob.mem (W64.to_uint (msg_ptr + msg_offset)));
      msg_offset <- (msg_offset + (W64.of_int 1));
      state <-
      (Array25.init
      (WArray200.get64
      (WArray200.set8 (WArray200.init64 (fun i_0 => state.[i_0]))
      (W64.to_uint state_offset)
      ((get8 (WArray200.init64 (fun i_0 => state.[i_0]))
       (W64.to_uint state_offset)) `^`
      byte))));
      state_offset <- (state_offset + (W64.of_int 1));
    }
    (state, state_offset) <@ __shake256_consider_permute (state,
    state_offset);
    state <-
    (Array25.init
    (WArray200.get64
    (WArray200.set8 (WArray200.init64 (fun i_0 => state.[i_0]))
    (W64.to_uint state_offset)
    ((get8 (WArray200.init64 (fun i_0 => state.[i_0]))
     (W64.to_uint state_offset)) `^`
    (W8.of_int 31)))));
    (state,  _4) <@ __shake256_consider_permute (state, state_offset);
    state <-
    (Array25.init
    (WArray200.get64
    (WArray200.set8 (WArray200.init64 (fun i_0 => state.[i_0])) (136 - 1)
    ((get8 (WArray200.init64 (fun i_0 => state.[i_0])) (136 - 1)) `^`
    (W8.of_int 128)))));
    state <@ _keccakf1600 (state);
    (* Erased call to unspill *)
    i <- 0;
    while ((i < 47)) {
      byte <- (get8 (WArray200.init64 (fun i_0 => state.[i_0])) i);
      out.[i] <- byte;
      i <- (i + 1);
    }
    return out;
  }
  proc __H_msg (out:W8.t Array47.t, r:W8.t Array32.t, pkseed:W8.t Array32.t,
                pkroot:W8.t Array32.t, ctx_ptr:W64.t, ctx_len:W64.t,
                msg_ptr:W64.t, msg_len:W64.t) : W8.t Array47.t = {
    
    out <- out;
    r <- r;
    pkseed <- pkseed;
    pkroot <- pkroot;
    ctx_ptr <- ctx_ptr;
    ctx_len <- ctx_len;
    msg_ptr <- msg_ptr;
    msg_len <- msg_len;
    out <@ h_msg (out, r, pkseed, pkroot, ctx_ptr, ctx_len, msg_ptr,
    msg_len);
    out <- out;
    return out;
  }
  proc pRF_msg (out:W8.t Array32.t, skprf:W8.t Array32.t,
                optrand:W8.t Array32.t, ctx_ptr:W64.t, ctx_len:W64.t,
                msg_ptr:W64.t, msg_len:W64.t) : W8.t Array32.t = {
    var state:W64.t Array25.t;
    var copied_32_bytes:W256.t;
    var state_offset:W64.t;
    var i:int;
    var copied_16_bytes:W128.t;
    var ctx_offset:W64.t;
    var byte:W8.t;
    var msg_offset:W64.t;
    var  _0:W64.t;
    var  _1:W64.t;
    var  _2:W64.t;
    var  _3:W64.t;
    var  _4:W64.t;
    state <- witness;
    (* Erased call to spill *)
    (* Erased call to spill *)
    state <@ __state_init (state);
    if ((32 = 16)) {
      copied_16_bytes <-
      (get128 (WArray32.init8 (fun i_0 => skprf.[i_0])) 0);
      state <-
      (Array25.init
      (WArray200.get64
      (WArray200.set128_direct (WArray200.init64 (fun i_0 => state.[i_0])) 0
      copied_16_bytes)));
      copied_16_bytes <-
      (get128 (WArray32.init8 (fun i_0 => optrand.[i_0])) 0);
      state <-
      (Array25.init
      (WArray200.get64
      (WArray200.set128_direct (WArray200.init64 (fun i_0 => state.[i_0])) 16
      copied_16_bytes)));
      state <-
      (Array25.init
      (WArray200.get64
      (WArray200.set8_direct (WArray200.init64 (fun i_0 => state.[i_0])) 32
      (W8.of_int 0))));
      state <-
      (Array25.init
      (WArray200.get64
      (WArray200.set8_direct (WArray200.init64 (fun i_0 => state.[i_0])) 33
      (truncateu8 ctx_len))));
      state_offset <- (W64.of_int 34);
    } else {
      if ((32 = 24)) {
        i <- 0;
        while ((i < 24)) {
          state <-
          (Array25.init
          (WArray200.get64
          (WArray200.set8 (WArray200.init64 (fun i_0 => state.[i_0])) 
          (i + 0) skprf.[i])));
          i <- (i + 1);
        }
        i <- 0;
        while ((i < 24)) {
          state <-
          (Array25.init
          (WArray200.get64
          (WArray200.set8 (WArray200.init64 (fun i_0 => state.[i_0]))
          (i + 24) optrand.[i])));
          i <- (i + 1);
        }
        state <-
        (Array25.init
        (WArray200.get64
        (WArray200.set8_direct (WArray200.init64 (fun i_0 => state.[i_0])) 48
        (W8.of_int 0))));
        state <-
        (Array25.init
        (WArray200.get64
        (WArray200.set8_direct (WArray200.init64 (fun i_0 => state.[i_0])) 49
        (truncateu8 ctx_len))));
        state_offset <- (W64.of_int 50);
      } else {
        if ((32 = 32)) {
          copied_32_bytes <-
          (get256 (WArray32.init8 (fun i_0 => skprf.[i_0])) 0);
          state <-
          (Array25.init
          (WArray200.get64
          (WArray200.set256_direct
          (WArray200.init64 (fun i_0 => state.[i_0])) 0 copied_32_bytes)));
          copied_32_bytes <-
          (get256 (WArray32.init8 (fun i_0 => optrand.[i_0])) 0);
          state <-
          (Array25.init
          (WArray200.get64
          (WArray200.set256_direct
          (WArray200.init64 (fun i_0 => state.[i_0])) 32 copied_32_bytes)));
          state <-
          (Array25.init
          (WArray200.get64
          (WArray200.set8_direct (WArray200.init64 (fun i_0 => state.[i_0]))
          64 (W8.of_int 0))));
          state <-
          (Array25.init
          (WArray200.get64
          (WArray200.set8_direct (WArray200.init64 (fun i_0 => state.[i_0]))
          65 (truncateu8 ctx_len))));
          state_offset <- (W64.of_int 66);
        } else {
          
        }
      }
    }
    ctx_offset <- (W64.of_int 0);
    (* Erased call to unspill *)
     _0 <- (init_msf);
    while ((ctx_offset \ult ctx_len)) {
      if (((W64.of_int 136) \ule state_offset)) {
        (* Erased call to spill *)
        state <@ _keccakf1600 (state);
        (* Erased call to unspill *)
         _1 <- (init_msf);
        state_offset <- (W64.of_int 0);
      } else {
        
      }
      byte <- (loadW8 Glob.mem (W64.to_uint (ctx_ptr + ctx_offset)));
      ctx_offset <- (ctx_offset + (W64.of_int 1));
      state <-
      (Array25.init
      (WArray200.get64
      (WArray200.set8 (WArray200.init64 (fun i_0 => state.[i_0]))
      (W64.to_uint state_offset)
      ((get8 (WArray200.init64 (fun i_0 => state.[i_0]))
       (W64.to_uint state_offset)) `^`
      byte))));
      state_offset <- (state_offset + (W64.of_int 1));
    }
    msg_offset <- (W64.of_int 0);
    (* Erased call to unspill *)
     _2 <- (init_msf);
    while ((msg_offset \ult msg_len)) {
      if (((W64.of_int 136) \ule state_offset)) {
        (* Erased call to spill *)
        state <@ _keccakf1600 (state);
        (* Erased call to unspill *)
         _3 <- (init_msf);
        state_offset <- (W64.of_int 0);
      } else {
        
      }
      byte <- (loadW8 Glob.mem (W64.to_uint (msg_ptr + msg_offset)));
      msg_offset <- (msg_offset + (W64.of_int 1));
      state <-
      (Array25.init
      (WArray200.get64
      (WArray200.set8 (WArray200.init64 (fun i_0 => state.[i_0]))
      (W64.to_uint state_offset)
      ((get8 (WArray200.init64 (fun i_0 => state.[i_0]))
       (W64.to_uint state_offset)) `^`
      byte))));
      state_offset <- (state_offset + (W64.of_int 1));
    }
    (state, state_offset) <@ __shake256_consider_permute (state,
    state_offset);
    state <-
    (Array25.init
    (WArray200.get64
    (WArray200.set8 (WArray200.init64 (fun i_0 => state.[i_0]))
    (W64.to_uint state_offset)
    ((get8 (WArray200.init64 (fun i_0 => state.[i_0]))
     (W64.to_uint state_offset)) `^`
    (W8.of_int 31)))));
    (state,  _4) <@ __shake256_consider_permute (state, state_offset);
    state <-
    (Array25.init
    (WArray200.get64
    (WArray200.set8 (WArray200.init64 (fun i_0 => state.[i_0])) (136 - 1)
    ((get8 (WArray200.init64 (fun i_0 => state.[i_0])) (136 - 1)) `^`
    (W8.of_int 128)))));
    state <@ _keccakf1600 (state);
    (* Erased call to unspill *)
    if ((32 = 16)) {
      copied_16_bytes <-
      (get128_direct (WArray200.init64 (fun i_0 => state.[i_0])) 0);
      out <-
      (Array32.init
      (WArray32.get8
      (WArray32.set128_direct (WArray32.init8 (fun i_0 => out.[i_0])) 0
      copied_16_bytes)));
    } else {
      if ((32 = 24)) {
        i <- 0;
        while ((i < 24)) {
          out.[i] <- (get8 (WArray200.init64 (fun i_0 => state.[i_0])) i);
          i <- (i + 1);
        }
      } else {
        if ((32 = 32)) {
          copied_32_bytes <-
          (get256_direct (WArray200.init64 (fun i_0 => state.[i_0])) 0);
          out <-
          (Array32.init
          (WArray32.get8
          (WArray32.set256_direct (WArray32.init8 (fun i_0 => out.[i_0])) 0
          copied_32_bytes)));
        } else {
          
        }
      }
    }
    return out;
  }
  proc __PRF_msg (out:W8.t Array32.t, skprf:W8.t Array32.t,
                  optrand:W8.t Array32.t, ctx_ptr:W64.t, ctx_len:W64.t,
                  msg_ptr:W64.t, msg_len:W64.t) : W8.t Array32.t = {
    
    out <- out;
    skprf <- skprf;
    optrand <- optrand;
    ctx_ptr <- ctx_ptr;
    ctx_len <- ctx_len;
    msg_ptr <- msg_ptr;
    msg_len <- msg_len;
    out <@ pRF_msg (out, skprf, optrand, ctx_ptr, ctx_len, msg_ptr, msg_len);
    out <- out;
    return out;
  }
  proc pRF (out:W8.t Array32.t, pkseed:W8.t Array32.t, skseed:W8.t Array32.t,
            adrs:W32.t Array8.t) : W8.t Array32.t = {
    var st:W256.t Array7.t;
    var adrs_bytes:W8.t Array32.t;
    var  _0:int;
    var  _1:int;
    var  _2:int;
    var  _3:W256.t Array7.t;
     _3 <- witness;
    adrs_bytes <- witness;
    st <- witness;
    (* Erased call to spill *)
    st <@ __state_init_avx2 ();
    (st,  _0) <@ a_N____absorb_avx2 (st, 0, pkseed, 0, 136);
    adrs_bytes <@ __adrs_to_bytes (adrs_bytes, adrs);
    (st,  _1) <@ a_32____absorb_avx2 (st, 32, adrs_bytes, 0, 136);
    (st,  _2) <@ a_N____absorb_avx2 (st, (32 + 32), skseed, 31, 136);
    (* Erased call to unspill *)
    ( _3, out) <@ a_N____squeeze_avx2 (st, out, 136);
    return out;
  }
  proc __PRF (out:W8.t Array32.t, pkseed:W8.t Array32.t,
              skseed:W8.t Array32.t, adrs:W32.t Array8.t) : W8.t Array32.t = {
    
    out <- out;
    pkseed <- pkseed;
    skseed <- skseed;
    adrs <- adrs;
    out <@ pRF (out, pkseed, skseed, adrs);
    out <- out;
    return out;
  }
  proc f (out:W8.t Array32.t, pkseed:W8.t Array32.t, adrs:W32.t Array8.t) : 
  W8.t Array32.t = {
    var st:W256.t Array7.t;
    var adrs_bytes:W8.t Array32.t;
    var  _0:int;
    var  _1:int;
    var  _2:int;
    var  _3:W256.t Array7.t;
     _3 <- witness;
    adrs_bytes <- witness;
    st <- witness;
    (* Erased call to spill *)
    st <@ __state_init_avx2 ();
    (st,  _0) <@ a_N____absorb_avx2 (st, 0, pkseed, 0, 136);
    adrs_bytes <@ __adrs_to_bytes (adrs_bytes, adrs);
    (st,  _1) <@ a_32____absorb_avx2 (st, 32, adrs_bytes, 0, 136);
    (st,  _2) <@ a_N____absorb_avx2 (st, (32 + 32), out, 31, 136);
    (* Erased call to unspill *)
    ( _3, out) <@ a_N____squeeze_avx2 (st, out, 136);
    return out;
  }
  proc __F (out:W8.t Array32.t, pkseed:W8.t Array32.t, adrs:W32.t Array8.t) : 
  W8.t Array32.t = {
    
    out <- out;
    pkseed <- pkseed;
    adrs <- adrs;
    out <@ f (out, pkseed, adrs);
    out <- out;
    return out;
  }
  proc h (out:W8.t Array32.t, pkseed:W8.t Array32.t, adrs:W32.t Array8.t,
          in1:W8.t Array32.t, in2:W8.t Array32.t) : W8.t Array32.t = {
    var st:W256.t Array7.t;
    var adrs_bytes:W8.t Array32.t;
    var  _0:int;
    var  _1:int;
    var  _2:int;
    var  _3:int;
    var  _4:W256.t Array7.t;
     _4 <- witness;
    adrs_bytes <- witness;
    st <- witness;
    (* Erased call to spill *)
    st <@ __state_init_avx2 ();
    (st,  _0) <@ a_N____absorb_avx2 (st, 0, pkseed, 0, 136);
    adrs_bytes <@ __adrs_to_bytes (adrs_bytes, adrs);
    (st,  _1) <@ a_32____absorb_avx2 (st, 32, adrs_bytes, 0, 136);
    (st,  _2) <@ a_N____absorb_avx2 (st, (32 + 32), in1, 0, 136);
    (st,  _3) <@ a_N____absorb_avx2 (st, ((2 * 32) + 32), in2, 31, 136);
    (* Erased call to unspill *)
    ( _4, out) <@ a_N____squeeze_avx2 (st, out, 136);
    return out;
  }
  proc __H (out:W8.t Array32.t, pkseed:W8.t Array32.t, adrs:W32.t Array8.t,
            in1:W8.t Array32.t, in2:W8.t Array32.t) : W8.t Array32.t = {
    
    out <- out;
    pkseed <- pkseed;
    adrs <- adrs;
    in1 <- in1;
    in2 <- in2;
    out <@ h (out, pkseed, adrs, in1, in2);
    out <- out;
    return out;
  }
  proc t_len (out:W8.t Array32.t, pkseed:W8.t Array32.t, adrs:W32.t Array8.t,
              chains:W8.t Array2144.t) : W8.t Array32.t = {
    var st:W256.t Array7.t;
    var adrs_bytes:W8.t Array32.t;
    var  _0:int;
    var  _1:int;
    var  _2:int;
    var  _3:W256.t Array7.t;
     _3 <- witness;
    adrs_bytes <- witness;
    st <- witness;
    (* Erased call to spill *)
    st <@ __state_init_avx2 ();
    (st,  _0) <@ a_N____absorb_avx2 (st, 0, pkseed, 0, 136);
    adrs_bytes <@ __adrs_to_bytes (adrs_bytes, adrs);
    (st,  _1) <@ a_32____absorb_avx2 (st, 32, adrs_bytes, 0, 136);
    (st,  _2) <@ a_LENN____absorb_avx2 (st, (32 + 32), chains, 31, 136);
    (* Erased call to unspill *)
    ( _3, out) <@ a_N____squeeze_avx2 (st, out, 136);
    return out;
  }
  proc __T_len (out:W8.t Array32.t, pkseed:W8.t Array32.t,
                adrs:W32.t Array8.t, chains:W8.t Array2144.t) : W8.t Array32.t = {
    
    out <- out;
    pkseed <- pkseed;
    adrs <- adrs;
    chains <- chains;
    out <@ t_len (out, pkseed, adrs, chains);
    out <- out;
    return out;
  }
  proc t_k (out:W8.t Array32.t, pkseed:W8.t Array32.t, adrs:W32.t Array8.t,
            roots:W8.t Array704.t) : W8.t Array32.t = {
    var st:W256.t Array7.t;
    var adrs_bytes:W8.t Array32.t;
    var  _0:int;
    var  _1:int;
    var  _2:int;
    var  _3:W256.t Array7.t;
     _3 <- witness;
    adrs_bytes <- witness;
    st <- witness;
    (* Erased call to spill *)
    st <@ __state_init_avx2 ();
    (st,  _0) <@ a_N____absorb_avx2 (st, 0, pkseed, 0, 136);
    adrs_bytes <@ __adrs_to_bytes (adrs_bytes, adrs);
    (st,  _1) <@ a_32____absorb_avx2 (st, 32, adrs_bytes, 0, 136);
    (st,  _2) <@ a_KN____absorb_avx2 (st, (32 + 32), roots, 31, 136);
    (* Erased call to unspill *)
    ( _3, out) <@ a_N____squeeze_avx2 (st, out, 136);
    return out;
  }
  proc __T_k (out:W8.t Array32.t, pkseed:W8.t Array32.t, adrs:W32.t Array8.t,
              roots:W8.t Array704.t) : W8.t Array32.t = {
    
    out <- out;
    pkseed <- pkseed;
    adrs <- adrs;
    roots <- roots;
    out <@ t_k (out, pkseed, adrs, roots);
    out <- out;
    return out;
  }
  proc __copy_nbytes (out:W8.t Array32.t, in_0:W8.t Array32.t) : W8.t Array32.t = {
    var inc:int;
    var i:int;
    inc <- (32 %/ 8);
    i <- 0;
    while ((i < inc)) {
      out <-
      (Array32.init
      (WArray32.get8
      (WArray32.set64_direct (WArray32.init8 (fun i_0 => out.[i_0])) 
      (8 * i) (get64_direct (WArray32.init8 (fun i_0 => in_0.[i_0])) (8 * i))
      )));
      i <- (i + 1);
    }
    return out;
  }
  proc __memcmp (a:W8.t Array32.t, b:W8.t Array32.t) : W8.t = {
    var acc:W8.t;
    var i:int;
    var t:W8.t;
    acc <- (W8.of_int 0);
    i <- 0;
    while ((i < 32)) {
      t <- a.[i];
      t <- (t `^` b.[i]);
      acc <- (acc `|` t);
      i <- (i + 1);
    }
    return acc;
  }
  proc baseb_wots_m____base_b (baseb:W32.t Array64.t, input:W8.t Array32.t) : 
  W32.t Array64.t = {
    var in_0:W64.t;
    var bits:W32.t;
    var total:W32.t;
    var in_byte:W32.t;
    var digit:W64.t;
    var out:int;
    var  _0:bool;
    var  _1:bool;
    var  _2:bool;
    var  _3:bool;
    var  _4:bool;
    in_0 <- (W64.of_int 0);
    bits <- (W32.of_int 0);
    total <- (W32.of_int 0);
    out <- 0;
    while ((out < 64)) {
      while ((bits \ult (W32.of_int 4))) {
        total <- (total `<<` (W8.of_int 8));
        in_byte <- (zeroextu32 input.[(W64.to_uint in_0)]);
        total <- (total `|` in_byte);
        in_0 <- (in_0 + (W64.of_int 1));
        bits <- (bits + (W32.of_int 8));
      }
      digit <- (zeroextu64 total);
      bits <- (bits - (W32.of_int 4));
      ( _0,  _1,  _2,  _3,  _4, digit) <- (SHR_64 digit (truncateu8 bits));
      digit <- (digit `&` (W64.of_int (16 - 1)));
      baseb.[out] <- (truncateu32 digit);
      out <- (out + 1);
    }
    return baseb;
  }
  proc baseb_wots_c____base_b (baseb:W32.t Array3.t, input:W8.t Array2.t) : 
  W32.t Array3.t = {
    var in_0:W64.t;
    var bits:W32.t;
    var total:W32.t;
    var in_byte:W32.t;
    var digit:W64.t;
    var out:int;
    var  _0:bool;
    var  _1:bool;
    var  _2:bool;
    var  _3:bool;
    var  _4:bool;
    in_0 <- (W64.of_int 0);
    bits <- (W32.of_int 0);
    total <- (W32.of_int 0);
    out <- 0;
    while ((out < 3)) {
      while ((bits \ult (W32.of_int 4))) {
        total <- (total `<<` (W8.of_int 8));
        in_byte <- (zeroextu32 input.[(W64.to_uint in_0)]);
        total <- (total `|` in_byte);
        in_0 <- (in_0 + (W64.of_int 1));
        bits <- (bits + (W32.of_int 8));
      }
      digit <- (zeroextu64 total);
      bits <- (bits - (W32.of_int 4));
      ( _0,  _1,  _2,  _3,  _4, digit) <- (SHR_64 digit (truncateu8 bits));
      digit <- (digit `&` (W64.of_int (16 - 1)));
      baseb.[out] <- (truncateu32 digit);
      out <- (out + 1);
    }
    return baseb;
  }
  proc __csum (msg:W32.t Array64.t) : W32.t = {
    var csum:W32.t;
    var i:int;
    csum <- (W32.of_int (64 * (16 - 1)));
    i <- 0;
    while ((i < 64)) {
      csum <- (csum - msg.[i]);
      i <- (i + 1);
    }
    csum <- (csum `<<` (W8.of_int ((8 - ((3 * 4) %% 8)) %% 8)));
    return csum;
  }
  proc __chain_lengths (lengths:W32.t Array67.t, msg:W8.t Array32.t) : 
  W32.t Array67.t = {
    var aux_0:W32.t Array3.t;
    var aux:W32.t Array64.t;
    var inc:int;
    var csum:W32.t;
    var csum_byte:W32.t;
    var k:int;
    var csum_basew:W8.t Array2.t;
    csum_basew <- witness;
    aux <@ baseb_wots_m____base_b ((Array64.init (fun i => lengths.[(0 + i)])
                                   ),
    msg);
    lengths <-
    (Array67.init
    (fun i => (if (0 <= i < (0 + 64)) then aux.[(i - 0)] else lengths.[i])));
    csum <@ __csum ((Array64.init (fun i => lengths.[(0 + i)])));
    inc <- (((3 * 4) + 7) %/ 8);
    k <- 0;
    while ((k < inc)) {
      csum_byte <- csum;
      csum_byte <- (csum_byte `>>` (W8.of_int (k * 8)));
      csum_byte <- (csum_byte `&` (W32.of_int 255));
      csum_basew.[(((((3 * 4) + 7) %/ 8) - 1) - k)] <-
      (truncateu8 csum_byte);
      k <- (k + 1);
    }
    aux_0 <@ baseb_wots_c____base_b ((Array3.init
                                     (fun i => lengths.[(64 + i)])),
    csum_basew);
    lengths <-
    (Array67.init
    (fun i => (if (64 <= i < (64 + 3)) then aux_0.[(i - 64)] else lengths.[i]))
    );
    return lengths;
  }
  proc wots_chains_x4 (chains:W8.t Array2144.t, pkseed:W8.t Array32.t,
                       adrs:W32.t Array8.t) : W8.t Array2144.t = {
    var inc:int;
    var i:int;
    var x:W64.t;
    var work:W8.t Array2176.t;
    var seed:W8.t Array32.t;
    var adrs_s:W32.t Array8.t;
    var batch:W64.t;
    var cha:W32.t;
    var j:int;
    var w67:W32.t Array8.t;
    var boff:W64.t;
    var pos:W32.t;
    var lanes:W8.t Array128.t;
    var  _0:W64.t;
    var  _1:W64.t;
    adrs_s <- witness;
    lanes <- witness;
    seed <- witness;
    w67 <- witness;
    work <- witness;
    inc <- (2144 %/ 8);
    i <- 0;
    while ((i < inc)) {
      x <-
      (get64_direct (WArray2144.init8 (fun i_0 => chains.[i_0])) (8 * i));
      work <-
      (Array2176.init
      (WArray2176.get8
      (WArray2176.set64_direct (WArray2176.init8 (fun i_0 => work.[i_0]))
      (8 * i) x)));
      i <- (i + 1);
    }
    inc <- (((((67 + 3) %/ 4) * 4) * 32) %/ 8);
    i <- (2144 %/ 8);
    while ((i < inc)) {
      work <-
      (Array2176.init
      (WArray2176.get8
      (WArray2176.set64_direct (WArray2176.init8 (fun i_0 => work.[i_0]))
      (8 * i) (W64.of_int 0))));
      i <- (i + 1);
    }
    (* Erased call to spill *)
    seed <@ __copy_nbytes (seed, pkseed);
    adrs_s <@ __adrs_clone (adrs_s, adrs);
    batch <- (W64.of_int 0);
    while ((batch \ult (W64.of_int ((((67 + 3) %/ 4) * 4) %/ 4)))) {
      cha <- (truncateu32 batch);
      cha <- (cha `<<` (W8.of_int 2));
      j <- 0;
      while ((j < 4)) {
        w67.[(2 * j)] <- cha;
        cha <- (cha + (W32.of_int 1));
        j <- (j + 1);
      }
      boff <- batch;
      boff <- (boff * (W64.of_int (4 * 32)));
      pos <- (W32.of_int 0);
      while ((pos \ult (W32.of_int (16 - 1)))) {
        j <- 0;
        while ((j < 4)) {
          w67.[((2 * j) + 1)] <- pos;
          j <- (j + 1);
        }
        (* Erased call to spill *)
        lanes <-
        (Array128.init (fun i_0 => work.[((W64.to_uint boff) + i_0)]));
        lanes <@ thash_x4_n__thash_x4_io (lanes, seed, adrs_s, w67);
        work <-
        (Array2176.init
        (fun i_0 => (if ((W64.to_uint boff) <= i_0 < ((W64.to_uint boff) +
                                                     128)) then lanes.[
                                                                (i_0 -
                                                                (W64.to_uint
                                                                boff))] else 
                    work.[i_0]))
        );
        (* Erased call to unspill *)
         _0 <- (init_msf);
        pos <- (pos + (W32.of_int 1));
      }
      batch <- (batch + (W64.of_int 1));
    }
    (* Erased call to unspill *)
     _1 <- (init_msf);
    inc <- (2144 %/ 8);
    i <- 0;
    while ((i < inc)) {
      x <- (get64_direct (WArray2176.init8 (fun i_0 => work.[i_0])) (8 * i));
      chains <-
      (Array2144.init
      (WArray2144.get8
      (WArray2144.set64_direct (WArray2144.init8 (fun i_0 => chains.[i_0]))
      (8 * i) x)));
      i <- (i + 1);
    }
    return chains;
  }
  proc __wots_chains_x4 (chains:W8.t Array2144.t, pkseed:W8.t Array32.t,
                         adrs:W32.t Array8.t) : W8.t Array2144.t = {
    
    chains <- chains;
    pkseed <- pkseed;
    adrs <- adrs;
    chains <@ wots_chains_x4 (chains, pkseed, adrs);
    chains <- chains;
    return chains;
  }
  proc wots_chains_refill_x4 (chains:W8.t Array2144.t, start:W32.t Array67.t,
                              stop:W32.t Array67.t, pkseed:W8.t Array32.t,
                              adrs:W32.t Array8.t) : W8.t Array2144.t = {
    var inc:int;
    var ms:W64.t;
    var i:int;
    var queue:W32.t Array68.t;
    var nq:W32.t;
    var one:W32.t;
    var s:W32.t;
    var st:W32.t Array68.t;
    var e:W32.t;
    var en:W32.t Array68.t;
    var idx:W64.t;
    var busy:W32.t;
    var nq_s:W32.t;
    var q_s:W32.t;
    var x:W64.t;
    var work:W8.t Array2176.t;
    var j:int;
    var lpos:W32.t Array4.t;
    var lstop:W32.t Array4.t;
    var lchain:W32.t Array4.t;
    var w:int;
    var cur:W8.t Array128.t;
    var seed:W8.t Array32.t;
    var adrs_s:W32.t Array8.t;
    var lw:W32.t;
    var w67:W32.t Array8.t;
    var act:W32.t;
    var q:W32.t;
    var p:W32.t;
    var c:W32.t;
    var off:W64.t;
    var fin:W32.t;
    var avail:W32.t;
    var go:W32.t;
    var nc:W32.t;
    var y:W64.t;
    var  _0:W64.t;
    adrs_s <- witness;
    cur <- witness;
    en <- witness;
    lchain <- witness;
    lpos <- witness;
    lstop <- witness;
    queue <- witness;
    seed <- witness;
    st <- witness;
    w67 <- witness;
    work <- witness;
    (* Erased call to spill *)
    ms <- (init_msf);
    inc <- (67 + 1);
    i <- 0;
    while ((i < inc)) {
      queue.[i] <- (W32.of_int 67);
      i <- (i + 1);
    }
    nq <- (W32.of_int 0);
    one <- (W32.of_int 1);
    i <- 0;
    while ((i < 67)) {
      s <- start.[i];
      st.[i] <- s;
      e <- stop.[i];
      en.[i] <- e;
      idx <- (zeroextu64 nq);
      queue.[(W64.to_uint idx)] <- (W32.of_int i);
      busy <- (W32.of_int 0);
      busy <- ((s \ult e) ? one : busy);
      nq <- (nq + busy);
      nq <- (protect_32 nq ms);
      i <- (i + 1);
    }
    idx <- (zeroextu64 nq);
    queue.[(W64.to_uint idx)] <- (W32.of_int 67);
    st.[67] <- (W32.of_int 0);
    en.[67] <- (W32.of_int 0);
    nq_s <- nq;
    q_s <- (W32.of_int 0);
    (* Erased call to unspill *)
    inc <- (2144 %/ 8);
    i <- 0;
    while ((i < inc)) {
      x <-
      (get64_direct (WArray2144.init8 (fun i_0 => chains.[i_0])) (8 * i));
      work <-
      (Array2176.init
      (WArray2176.get8
      (WArray2176.set64_direct (WArray2176.init8 (fun i_0 => work.[i_0]))
      (8 * i) x)));
      i <- (i + 1);
    }
    inc <- (((67 + 1) * 32) %/ 8);
    i <- (2144 %/ 8);
    while ((i < inc)) {
      work <-
      (Array2176.init
      (WArray2176.get8
      (WArray2176.set64_direct (WArray2176.init8 (fun i_0 => work.[i_0]))
      (8 * i) (W64.of_int 0))));
      i <- (i + 1);
    }
    j <- 0;
    while ((j < 4)) {
      lpos.[j] <- (W32.of_int 0);
      lstop.[j] <- (W32.of_int 0);
      lchain.[j] <- (W32.of_int 67);
      inc <- (32 %/ 8);
      w <- 0;
      while ((w < inc)) {
        cur <-
        (Array128.init
        (WArray128.get8
        (WArray128.set64_direct (WArray128.init8 (fun i_0 => cur.[i_0]))
        ((j * 32) + (8 * w)) (W64.of_int 0))));
        w <- (w + 1);
      }
      j <- (j + 1);
    }
    seed <@ __copy_nbytes (seed, pkseed);
    adrs_s <@ __adrs_clone (adrs_s, adrs);
    q <- q_s;
    nq <- nq_s;
    act <- (W32.of_int 0);
    one <- (W32.of_int 1);
    j <- 0;
    while ((j < 4)) {
      p <- lpos.[j];
      e <- lstop.[j];
      c <- lchain.[j];
      c <- (protect_32 c ms);
      busy <- (W32.of_int 0);
      busy <- ((p \ult e) ? one : busy);
      p <- (p + busy);
      off <- (zeroextu64 c);
      off <- (off * (W64.of_int 32));
      inc <- (32 %/ 8);
      w <- 0;
      while ((w < inc)) {
        x <-
        (get64_direct (WArray128.init8 (fun i_0 => cur.[i_0]))
        ((j * 32) + (8 * w)));
        work <-
        (Array2176.init
        (WArray2176.get8
        (WArray2176.set64_direct (WArray2176.init8 (fun i_0 => work.[i_0]))
        (W64.to_uint (off + (W64.of_int (8 * w)))) x)));
        w <- (w + 1);
      }
      fin <- (W32.of_int 0);
      fin <- ((p = e) ? one : fin);
      avail <- (W32.of_int 0);
      avail <- ((q \ult nq) ? one : avail);
      go <- fin;
      go <- (go `&` avail);
      q <- (protect_32 q ms);
      idx <- (zeroextu64 q);
      nc <- queue.[(W64.to_uint idx)];
      nc <- (protect_32 nc ms);
      c <- ((fin <> (W32.of_int 0)) ? nc : c);
      idx <- (zeroextu64 nc);
      s <- st.[(W64.to_uint idx)];
      p <- ((fin <> (W32.of_int 0)) ? s : p);
      s <- en.[(W64.to_uint idx)];
      e <- ((fin <> (W32.of_int 0)) ? s : e);
      off <- (zeroextu64 nc);
      off <- (off * (W64.of_int 32));
      inc <- (32 %/ 8);
      w <- 0;
      while ((w < inc)) {
        x <-
        (get64_direct (WArray128.init8 (fun i_0 => cur.[i_0]))
        ((j * 32) + (8 * w)));
        y <-
        (get64_direct (WArray2176.init8 (fun i_0 => work.[i_0]))
        (W64.to_uint (off + (W64.of_int (8 * w)))));
        x <- ((fin <> (W32.of_int 0)) ? y : x);
        cur <-
        (Array128.init
        (WArray128.get8
        (WArray128.set64_direct (WArray128.init8 (fun i_0 => cur.[i_0]))
        ((j * 32) + (8 * w)) x)));
        w <- (w + 1);
      }
      q <- (q + go);
      lpos.[j] <- p;
      lstop.[j] <- e;
      lchain.[j] <- c;
      busy <- (W32.of_int 0);
      busy <- ((p \ult e) ? one : busy);
      act <- (act + busy);
      j <- (j + 1);
    }
    q_s <- q;
    act <- (protect_32 act ms);
    while ((act <> (W32.of_int 0))) {
      j <- 0;
      while ((j < 4)) {
        lw <- lchain.[j];
        w67.[(2 * j)] <- lw;
        lw <- lpos.[j];
        w67.[((2 * j) + 1)] <- lw;
        j <- (j + 1);
      }
      cur <@ thash_x4_n__thash_x4_io (cur, seed, adrs_s, w67);
      ms <- (init_msf);
      q <- q_s;
      nq <- nq_s;
      act <- (W32.of_int 0);
      one <- (W32.of_int 1);
      j <- 0;
      while ((j < 4)) {
        p <- lpos.[j];
        e <- lstop.[j];
        c <- lchain.[j];
        c <- (protect_32 c ms);
        busy <- (W32.of_int 0);
        busy <- ((p \ult e) ? one : busy);
        p <- (p + busy);
        off <- (zeroextu64 c);
        off <- (off * (W64.of_int 32));
        inc <- (32 %/ 8);
        w <- 0;
        while ((w < inc)) {
          x <-
          (get64_direct (WArray128.init8 (fun i_0 => cur.[i_0]))
          ((j * 32) + (8 * w)));
          work <-
          (Array2176.init
          (WArray2176.get8
          (WArray2176.set64_direct (WArray2176.init8 (fun i_0 => work.[i_0]))
          (W64.to_uint (off + (W64.of_int (8 * w)))) x)));
          w <- (w + 1);
        }
        fin <- (W32.of_int 0);
        fin <- ((p = e) ? one : fin);
        avail <- (W32.of_int 0);
        avail <- ((q \ult nq) ? one : avail);
        go <- fin;
        go <- (go `&` avail);
        q <- (protect_32 q ms);
        idx <- (zeroextu64 q);
        nc <- queue.[(W64.to_uint idx)];
        nc <- (protect_32 nc ms);
        c <- ((fin <> (W32.of_int 0)) ? nc : c);
        idx <- (zeroextu64 nc);
        s <- st.[(W64.to_uint idx)];
        p <- ((fin <> (W32.of_int 0)) ? s : p);
        s <- en.[(W64.to_uint idx)];
        e <- ((fin <> (W32.of_int 0)) ? s : e);
        off <- (zeroextu64 nc);
        off <- (off * (W64.of_int 32));
        inc <- (32 %/ 8);
        w <- 0;
        while ((w < inc)) {
          x <-
          (get64_direct (WArray128.init8 (fun i_0 => cur.[i_0]))
          ((j * 32) + (8 * w)));
          y <-
          (get64_direct (WArray2176.init8 (fun i_0 => work.[i_0]))
          (W64.to_uint (off + (W64.of_int (8 * w)))));
          x <- ((fin <> (W32.of_int 0)) ? y : x);
          cur <-
          (Array128.init
          (WArray128.get8
          (WArray128.set64_direct (WArray128.init8 (fun i_0 => cur.[i_0]))
          ((j * 32) + (8 * w)) x)));
          w <- (w + 1);
        }
        q <- (q + go);
        lpos.[j] <- p;
        lstop.[j] <- e;
        lchain.[j] <- c;
        busy <- (W32.of_int 0);
        busy <- ((p \ult e) ? one : busy);
        act <- (act + busy);
        j <- (j + 1);
      }
      q_s <- q;
      act <- (protect_32 act ms);
    }
    (* Erased call to unspill *)
     _0 <- (init_msf);
    inc <- (2144 %/ 8);
    i <- 0;
    while ((i < inc)) {
      x <- (get64_direct (WArray2176.init8 (fun i_0 => work.[i_0])) (8 * i));
      chains <-
      (Array2144.init
      (WArray2144.get8
      (WArray2144.set64_direct (WArray2144.init8 (fun i_0 => chains.[i_0]))
      (8 * i) x)));
      i <- (i + 1);
    }
    return chains;
  }
  proc __wots_chains_refill_x4 (chains:W8.t Array2144.t,
                                start:W32.t Array67.t, stop:W32.t Array67.t,
                                pkseed:W8.t Array32.t, adrs:W32.t Array8.t) : 
  W8.t Array2144.t = {
    
    chains <- chains;
    start <- start;
    stop <- stop;
    pkseed <- pkseed;
    adrs <- adrs;
    chains <@ wots_chains_refill_x4 (chains, start, stop, pkseed, adrs);
    chains <- chains;
    return chains;
  }
  proc wots_sk_x4 (chains:W8.t Array2144.t, skseed:W8.t Array32.t,
                   pkseed:W8.t Array32.t, skadrs:W32.t Array8.t) : W8.t Array2144.t = {
    var aux:W8.t Array32.t;
    var inc:int;
    var seed:W8.t Array32.t;
    var adrs_s:W32.t Array8.t;
    var j:int;
    var seeds:W8.t Array128.t;
    var batch:W64.t;
    var zero:W32.t;
    var cha:W32.t;
    var w67:W32.t Array8.t;
    var boff:W64.t;
    var work:W8.t Array2176.t;
    var lanes:W8.t Array128.t;
    var i:int;
    var x:W64.t;
    var  _0:W64.t;
    var  _1:W64.t;
    adrs_s <- witness;
    lanes <- witness;
    seed <- witness;
    seeds <- witness;
    w67 <- witness;
    work <- witness;
    (* Erased call to spill *)
    seed <@ __copy_nbytes (seed, pkseed);
    adrs_s <@ __adrs_clone (adrs_s, skadrs);
    j <- 0;
    while ((j < 4)) {
      aux <@ __copy_nbytes ((Array32.init
                            (fun i_0 => seeds.[((j * 32) + i_0)])),
      skseed);
      seeds <-
      (Array128.init
      (fun i_0 => (if ((j * 32) <= i_0 < ((j * 32) + 32)) then aux.[(
                                                                    i_0 -
                                                                    (j * 32))] else 
                  seeds.[i_0]))
      );
      j <- (j + 1);
    }
    batch <- (W64.of_int 0);
    while ((batch \ult (W64.of_int ((((67 + 3) %/ 4) * 4) %/ 4)))) {
      zero <- (W32.of_int 0);
      cha <- (truncateu32 batch);
      cha <- (cha `<<` (W8.of_int 2));
      j <- 0;
      while ((j < 4)) {
        w67.[(2 * j)] <- cha;
        w67.[((2 * j) + 1)] <- zero;
        cha <- (cha + (W32.of_int 1));
        j <- (j + 1);
      }
      boff <- batch;
      boff <- (boff * (W64.of_int (4 * 32)));
      (* Erased call to spill *)
      lanes <-
      (Array128.init (fun i_0 => work.[((W64.to_uint boff) + i_0)]));
      lanes <@ thash_x4_n__thash_x4 (lanes, seeds, seed, adrs_s, w67);
      (* Erased call to unspill *)
       _0 <- (init_msf);
      work <-
      (Array2176.init
      (fun i_0 => (if ((W64.to_uint boff) <= i_0 < ((W64.to_uint boff) + 128)) then 
                  lanes.[(i_0 - (W64.to_uint boff))] else work.[i_0]))
      );
      batch <- (batch + (W64.of_int 1));
    }
    (* Erased call to unspill *)
     _1 <- (init_msf);
    inc <- (2144 %/ 8);
    i <- 0;
    while ((i < inc)) {
      x <- (get64_direct (WArray2176.init8 (fun i_0 => work.[i_0])) (8 * i));
      chains <-
      (Array2144.init
      (WArray2144.get8
      (WArray2144.set64_direct (WArray2144.init8 (fun i_0 => chains.[i_0]))
      (8 * i) x)));
      i <- (i + 1);
    }
    return chains;
  }
  proc __wots_sk_x4 (chains:W8.t Array2144.t, skseed:W8.t Array32.t,
                     pkseed:W8.t Array32.t, skadrs:W32.t Array8.t) : 
  W8.t Array2144.t = {
    
    chains <- chains;
    skseed <- skseed;
    pkseed <- pkseed;
    skadrs <- skadrs;
    chains <@ wots_sk_x4 (chains, skseed, pkseed, skadrs);
    chains <- chains;
    return chains;
  }
  proc wots_leaves_x4 (leaves:W8.t Array128.t, skseed:W8.t Array32.t,
                       pkseed:W8.t Array32.t, adrs:W32.t Array8.t, idx:W32.t) : 
  W8.t Array128.t = {
    var aux:W8.t Array32.t;
    var inc:int;
    var seed:W8.t Array32.t;
    var l:int;
    var seeds:W8.t Array128.t;
    var adrs_hash:W32.t Array8.t;
    var adrs_prf:W32.t Array8.t;
    var adrs_pk:W32.t Array8.t;
    var lw:W32.t;
    var wh:W32.t Array12.t;
    var kp:W32.t Array4.t;
    var chain:W32.t;
    var cur:W8.t Array128.t;
    var pos:W32.t;
    var next:W8.t Array128.t;
    var off:W64.t;
    var w:int;
    var x:W64.t;
    var pks:W8.t Array8576.t;
    var  _0:W64.t;
    var  _1:W64.t;
    var  _2:W64.t;
    var  _3:W64.t;
    adrs_hash <- witness;
    adrs_pk <- witness;
    adrs_prf <- witness;
    cur <- witness;
    kp <- witness;
    next <- witness;
    pks <- witness;
    seed <- witness;
    seeds <- witness;
    wh <- witness;
    (* Erased call to spill *)
    seed <@ __copy_nbytes (seed, pkseed);
    l <- 0;
    while ((l < 4)) {
      aux <@ __copy_nbytes ((Array32.init (fun i => seeds.[((l * 32) + i)])),
      skseed);
      seeds <-
      (Array128.init
      (fun i => (if ((l * 32) <= i < ((l * 32) + 32)) then aux.[(i -
                                                                (l * 32))] else 
                seeds.[i]))
      );
      l <- (l + 1);
    }
    adrs_hash <@ __adrs_clone (adrs_hash, adrs);
    adrs_hash <@ __adrs_set_type_and_clear (adrs_hash, 0);
    adrs_prf <@ __adrs_clone (adrs_prf, adrs);
    adrs_prf <@ __adrs_set_type_and_clear (adrs_prf, 5);
    adrs_pk <@ __adrs_clone (adrs_pk, adrs);
    adrs_pk <@ __adrs_set_type_and_clear (adrs_pk, 1);
    l <- 0;
    while ((l < 4)) {
      lw <- idx;
      lw <- (lw + (W32.of_int l));
      wh.[(8 + l)] <- lw;
      kp.[l] <- lw;
      l <- (l + 1);
    }
    chain <- (W32.of_int 0);
    while ((chain \ult (W32.of_int 67))) {
      l <- 0;
      while ((l < 4)) {
        wh.[(2 * l)] <- chain;
        wh.[((2 * l) + 1)] <- (W32.of_int 0);
        l <- (l + 1);
      }
      (* Erased call to spill *)
      cur <@ thash_x4_n_kp__thash_x4 (cur, seeds, seed, adrs_prf, wh);
      pos <- (W32.of_int 0);
      while ((pos \ult (W32.of_int (16 - 2)))) {
        l <- 0;
        while ((l < 4)) {
          wh.[((2 * l) + 1)] <- pos;
          l <- (l + 1);
        }
        (* Erased call to spill *)
        next <@ thash_x4_n_kp__thash_x4 (next, cur, seed, adrs_hash, wh);
        (* Erased call to unspill *)
         _0 <- (init_msf);
        pos <- (pos + (W32.of_int 1));
        l <- 0;
        while ((l < 4)) {
          wh.[((2 * l) + 1)] <- pos;
          l <- (l + 1);
        }
        (* Erased call to spill *)
        cur <@ thash_x4_n_kp__thash_x4 (cur, next, seed, adrs_hash, wh);
        (* Erased call to unspill *)
         _1 <- (init_msf);
        pos <- (pos + (W32.of_int 1));
      }
      l <- 0;
      while ((l < 4)) {
        wh.[((2 * l) + 1)] <- pos;
        l <- (l + 1);
      }
      next <@ thash_x4_n_kp__thash_x4 (next, cur, seed, adrs_hash, wh);
      (* Erased call to unspill *)
       _2 <- (init_msf);
      off <- (zeroextu64 chain);
      off <- (off * (W64.of_int 32));
      l <- 0;
      while ((l < 4)) {
        inc <- (32 %/ 8);
        w <- 0;
        while ((w < inc)) {
          x <-
          (get64_direct (WArray128.init8 (fun i => next.[i]))
          ((l * 32) + (8 * w)));
          pks <-
          (Array8576.init
          (WArray8576.get8
          (WArray8576.set64_direct (WArray8576.init8 (fun i => pks.[i]))
          (W64.to_uint
          (((W64.of_int ((l * 67) * 32)) + off) + (W64.of_int (8 * w)))) 
          x)));
          w <- (w + 1);
        }
        l <- (l + 1);
      }
      chain <- (chain + (W32.of_int 1));
    }
    (* Erased call to unspill *)
     _3 <- (init_msf);
    leaves <@ t_len_x4 (leaves, pks, seed, adrs_pk, kp);
    return leaves;
  }
  proc __wots_leaves_x4 (leaves:W8.t Array128.t, skseed:W8.t Array32.t,
                         pkseed:W8.t Array32.t, adrs:W32.t Array8.t,
                         idx:W32.t) : W8.t Array128.t = {
    
    leaves <- leaves;
    skseed <- skseed;
    pkseed <- pkseed;
    adrs <- adrs;
    idx <- idx;
    leaves <@ wots_leaves_x4 (leaves, skseed, pkseed, adrs, idx);
    leaves <- leaves;
    return leaves;
  }
  proc wots_pkgen (pk:W8.t Array32.t, skseed:W8.t Array32.t,
                   pkseed:W8.t Array32.t, adrs:W32.t Array8.t) : W8.t Array32.t *
                                                                 W32.t Array8.t = {
    var adrs_key:W32.t Array8.t;
    var kpa:W32.t;
    var chains:W8.t Array2144.t;
    var  _0:W64.t;
    var  _1:W64.t;
    var  _2:W64.t;
    var  _3:W64.t;
    adrs_key <- witness;
    chains <- witness;
    (* Erased call to spill *)
    adrs_key <@ __adrs_clone (adrs_key, adrs);
    adrs_key <@ __adrs_set_type_and_clear (adrs_key, 5);
    kpa <@ __adrs_get_key_pair_addr (adrs);
    adrs_key <@ __adrs_set_key_pair_addr (adrs_key, kpa);
    (* Erased call to spill *)
    chains <@ __wots_sk_x4 (chains, skseed, pkseed, adrs_key);
    (* Erased call to unspill *)
     _0 <- (init_msf);
    (* Erased call to spill *)
    chains <@ __wots_chains_x4 (chains, pkseed, adrs);
    (* Erased call to unspill *)
     _1 <- (init_msf);
    adrs_key <@ __adrs_set_type_and_clear (adrs_key, 1);
    kpa <@ __adrs_get_key_pair_addr (adrs);
    adrs_key <@ __adrs_set_key_pair_addr (adrs_key, kpa);
    (* Erased call to unspill *)
     _2 <- (init_msf);
    (* Erased call to spill *)
    pk <@ __T_len (pk, pkseed, adrs_key, chains);
    (* Erased call to unspill *)
     _3 <- (init_msf);
    return (pk, adrs);
  }
  proc __wots_pkgen (pk:W8.t Array32.t, skseed:W8.t Array32.t,
                     pkseed:W8.t Array32.t, adrs:W32.t Array8.t) : W8.t Array32.t *
                                                                   W32.t Array8.t = {
    
    pk <- pk;
    skseed <- skseed;
    pkseed <- pkseed;
    adrs <- adrs;
    (pk, adrs) <@ wots_pkgen (pk, skseed, pkseed, adrs);
    pk <- pk;
    adrs <- adrs;
    return (pk, adrs);
  }
  proc wots_sign (sig_wots:W8.t Array2144.t, m:W8.t Array32.t,
                  skseed:W8.t Array32.t, pkseed:W8.t Array32.t,
                  adrs:W32.t Array8.t) : W8.t Array2144.t * W32.t Array8.t = {
    var lengths:W32.t Array67.t;
    var skadrs:W32.t Array8.t;
    var kpa:W32.t;
    var pos:W32.t;
    var j:int;
    var start:W32.t Array67.t;
    var  _0:W64.t;
    var  _1:W64.t;
    lengths <- witness;
    skadrs <- witness;
    start <- witness;
    lengths <@ __chain_lengths (lengths, m);
    skadrs <@ __adrs_clone (skadrs, adrs);
    skadrs <@ __adrs_set_type_and_clear (skadrs, 5);
    kpa <@ __adrs_get_key_pair_addr (adrs);
    skadrs <@ __adrs_set_key_pair_addr (skadrs, kpa);
    (* Erased call to spill *)
    sig_wots <@ __wots_sk_x4 (sig_wots, skseed, pkseed, skadrs);
    (* Erased call to unspill *)
     _0 <- (init_msf);
    pos <- (W32.of_int 0);
    j <- 0;
    while ((j < 67)) {
      start.[j] <- pos;
      j <- (j + 1);
    }
    (* Erased call to spill *)
    sig_wots <@ __wots_chains_refill_x4 (sig_wots, start, lengths, pkseed,
    adrs);
    (* Erased call to unspill *)
     _1 <- (init_msf);
    return (sig_wots, adrs);
  }
  proc __wots_sign (sig_wots:W8.t Array2144.t, m:W8.t Array32.t,
                    skseed:W8.t Array32.t, pkseed:W8.t Array32.t,
                    adrs:W32.t Array8.t) : W8.t Array2144.t * W32.t Array8.t = {
    
    sig_wots <- sig_wots;
    m <- m;
    skseed <- skseed;
    pkseed <- pkseed;
    adrs <- adrs;
    (sig_wots, adrs) <@ wots_sign (sig_wots, m, skseed, pkseed, adrs);
    sig_wots <- sig_wots;
    adrs <- adrs;
    return (sig_wots, adrs);
  }
  proc wots_pkfromsig (pk_wots:W8.t Array32.t, sig_wots:W8.t Array2144.t,
                       m:W8.t Array32.t, pkseed:W8.t Array32.t,
                       adrs:W32.t Array8.t) : W8.t Array32.t * W32.t Array8.t = {
    var lengths:W32.t Array67.t;
    var j:int;
    var sigvals:W8.t Array2144.t;
    var pos:W32.t;
    var stop:W32.t Array67.t;
    var wotspkADRS:W32.t Array8.t;
    var kpa:W32.t;
    var  _0:W64.t;
    var  _1:W64.t;
    var  _2:W64.t;
    lengths <- witness;
    sigvals <- witness;
    stop <- witness;
    wotspkADRS <- witness;
    (* Erased call to spill *)
    lengths <@ __chain_lengths (lengths, m);
    j <- 0;
    while ((j < 2144)) {
      sigvals.[j] <- sig_wots.[j];
      j <- (j + 1);
    }
    pos <- (W32.of_int (16 - 1));
    j <- 0;
    while ((j < 67)) {
      stop.[j] <- pos;
      j <- (j + 1);
    }
    (* Erased call to spill *)
    sigvals <@ __wots_chains_refill_x4 (sigvals, lengths, stop, pkseed,
    adrs);
    (* Erased call to unspill *)
     _0 <- (init_msf);
    wotspkADRS <@ __adrs_clone (wotspkADRS, adrs);
    wotspkADRS <@ __adrs_set_type_and_clear (wotspkADRS, 1);
    kpa <@ __adrs_get_key_pair_addr (adrs);
    wotspkADRS <@ __adrs_set_key_pair_addr (wotspkADRS, kpa);
    (* Erased call to unspill *)
     _1 <- (init_msf);
    (* Erased call to spill *)
    pk_wots <@ __T_len (pk_wots, pkseed, wotspkADRS, sigvals);
    (* Erased call to unspill *)
     _2 <- (init_msf);
    return (pk_wots, adrs);
  }
  proc __wots_pkfromsig (pk_wots:W8.t Array32.t, sig_wots:W8.t Array2144.t,
                         m:W8.t Array32.t, pkseed:W8.t Array32.t,
                         adrs:W32.t Array8.t) : W8.t Array32.t *
                                                W32.t Array8.t = {
    
    pk_wots <- pk_wots;
    sig_wots <- sig_wots;
    m <- m;
    pkseed <- pkseed;
    adrs <- adrs;
    (pk_wots, adrs) <@ wots_pkfromsig (pk_wots, sig_wots, m, pkseed, adrs);
    pk_wots <- pk_wots;
    adrs <- adrs;
    return (pk_wots, adrs);
  }
  proc __tree_label (i:W32.t, z:W32.t) : W64.t = {
    var label:W64.t;
    var exp:W32.t;
    var pow:W64.t;
    var i_64:W64.t;
    var  _0:bool;
    var  _1:bool;
    var  _2:bool;
    var  _3:bool;
    var  _4:bool;
    var  _5:bool;
    var  _6:bool;
    var  _7:bool;
    var  _8:bool;
    var  _9:bool;
    exp <- (W32.of_int (8 + 1));
    pow <- (W64.of_int 1);
    ( _0,  _1,  _2,  _3,  _4, pow) <- (SHL_64 pow (truncateu8 exp));
    label <- pow;
    exp <- (exp - z);
    pow <- (W64.of_int 1);
    ( _5,  _6,  _7,  _8,  _9, pow) <- (SHL_64 pow (truncateu8 exp));
    label <- (label - pow);
    i_64 <- (zeroextu64 i);
    label <- (label + i_64);
    return label;
  }
  proc xmss_node (root:W8.t Array32.t, skseed:W8.t Array32.t, i:W32.t,
                  z:W32.t, pkseed:W8.t Array32.t, adrs:W32.t Array8.t) : 
  W8.t Array32.t * W32.t Array8.t = {
    var aux_0:W32.t Array8.t;
    var aux:W8.t Array32.t;
    var node_addr:W64.t;
    var layer:W32.t;
    var exp:W32.t;
    var pow:W64.t;
    var node:W32.t;
    var rightmost:W32.t;
    var lnode_i:W32.t;
    var lnode_z:W32.t;
    var label:W64.t;
    var lnode:W64.t;
    var avail_nodes:W32.t;
    var rnode:W64.t;
    var buf_l:W8.t Array32.t;
    var flat_tree:W8.t Array16352.t;
    var buf_r:W8.t Array32.t;
    var j:int;
    var w67:W32.t Array8.t;
    var idx:W32.t;
    var children:W8.t Array256.t;
    var parents:W8.t Array128.t;
    var leaves:W8.t Array128.t;
    var  _0:bool;
    var  _1:bool;
    var  _2:bool;
    var  _3:bool;
    var  _4:bool;
    var  _5:W64.t;
    var  _6:W64.t;
    var  _7:W64.t;
    var  _8:W64.t;
    var  _9:W64.t;
    var  _10:W64.t;
    buf_l <- witness;
    buf_r <- witness;
    children <- witness;
    flat_tree <- witness;
    leaves <- witness;
    parents <- witness;
    w67 <- witness;
    (* Erased call to spill *)
    node_addr <- (W64.of_int 0);
    layer <- (W32.of_int 0);
    while ((layer \ule z)) {
      (* Erased call to spill *)
      exp <- z;
      exp <- (exp - layer);
      pow <- (W64.of_int 1);
      ( _0,  _1,  _2,  _3,  _4, pow) <- (SHL_64 pow (truncateu8 exp));
      node <- (truncateu32 pow);
      rightmost <- (truncateu32 pow);
      node <- (node * i);
      rightmost <- (rightmost + node);
      while ((node \ult rightmost)) {
        (* Erased call to spill *)
        if ((layer = (W32.of_int 0))) {
          adrs <@ __adrs_set_type_and_clear (adrs, 0);
          adrs <@ __adrs_set_key_pair_addr (adrs, node);
          node_addr <- (zeroextu64 node);
          node_addr <- (node_addr * (W64.of_int 32));
          avail_nodes <- rightmost;
          avail_nodes <- (avail_nodes - node);
          if (((W32.of_int 4) \ule avail_nodes)) {
            leaves <-
            (Array128.init
            (fun i_0 => flat_tree.[((W64.to_uint node_addr) + i_0)]));
            (* Erased call to spill *)
            leaves <@ __wots_leaves_x4 (leaves, skseed, pkseed, adrs, node);
            (* Erased call to unspill *)
             _7 <- (init_msf);
            flat_tree <-
            (Array16352.init
            (fun i_0 => (if ((W64.to_uint node_addr) <= i_0 < ((W64.to_uint
                                                               node_addr) +
                                                              128)) then 
                        leaves.[(i_0 - (W64.to_uint node_addr))] else 
                        flat_tree.[i_0]))
            );
            (* Erased call to unspill *)
            node <- (node + (W32.of_int 3));
            (* Erased call to spill *)
          } else {
            (aux, aux_0) <@ __wots_pkgen ((Array32.init
                                          (fun i_0 => flat_tree.[((
                                                                  W64.to_uint
                                                                  node_addr) +
                                                                 i_0)])
                                          ),
            skseed, pkseed, adrs);
            flat_tree <-
            (Array16352.init
            (fun i_0 => (if ((W64.to_uint node_addr) <= i_0 < ((W64.to_uint
                                                               node_addr) +
                                                              32)) then 
                        aux.[(i_0 - (W64.to_uint node_addr))] else flat_tree.[
                                                                   i_0]))
            );
            adrs <- aux_0;
          }
        } else {
          lnode_i <- node;
          lnode_i <- (lnode_i * (W32.of_int 2));
          lnode_z <- layer;
          lnode_z <- (lnode_z - (W32.of_int 1));
          label <@ __tree_label (lnode_i, lnode_z);
          lnode <- label;
          lnode <- (lnode * (W64.of_int 32));
          adrs <@ __adrs_set_type_and_clear (adrs, 2);
          adrs <@ __adrs_set_tree_height (adrs, layer);
          adrs <@ __adrs_set_tree_index (adrs, node);
          label <@ __tree_label (node, layer);
          node_addr <- label;
          node_addr <- (node_addr * (W64.of_int 32));
          avail_nodes <- rightmost;
          avail_nodes <- (avail_nodes - node);
          if (((W32.of_int 4) \ule avail_nodes)) {
            j <- 0;
            while ((j < 4)) {
              w67.[(2 * j)] <- layer;
              idx <- node;
              idx <- (idx + (W32.of_int j));
              w67.[((2 * j) + 1)] <- idx;
              j <- (j + 1);
            }
            (* Erased call to spill *)
            children <-
            (Array256.init
            (fun i_0 => flat_tree.[((W64.to_uint lnode) + i_0)]));
            parents <@ thash_x4_2n__thash_x4 (parents, children, pkseed,
            adrs, w67);
            flat_tree <-
            (Array16352.init
            (fun i_0 => (if ((W64.to_uint lnode) <= i_0 < ((W64.to_uint 
                                                           lnode) +
                                                          256)) then 
                        children.[(i_0 - (W64.to_uint lnode))] else flat_tree.[
                                                                    i_0]))
            );
            (* Erased call to unspill *)
             _6 <- (init_msf);
            j <- 0;
            while ((j < 4)) {
              aux <@ __copy_nbytes ((Array32.init
                                    (fun i_0 => flat_tree.[((W64.to_uint
                                                            (node_addr +
                                                            (W64.of_int
                                                            (j * 32)))) +
                                                           i_0)])
                                    ),
              (Array32.init (fun i_0 => parents.[((j * 32) + i_0)])));
              flat_tree <-
              (Array16352.init
              (fun i_0 => (if ((W64.to_uint
                               (node_addr + (W64.of_int (j * 32)))) <= 
                              i_0 < ((W64.to_uint
                                     (node_addr + (W64.of_int (j * 32)))) +
                                    32)) then aux.[(i_0 -
                                                   (W64.to_uint
                                                   (node_addr +
                                                   (W64.of_int (j * 32)))))] else 
                          flat_tree.[i_0]))
              );
              j <- (j + 1);
            }
            (* Erased call to unspill *)
            node <- (node + (W32.of_int 3));
            (* Erased call to spill *)
          } else {
            rnode <- lnode;
            rnode <- (rnode + (W64.of_int 32));
            buf_l <@ __copy_nbytes (buf_l,
            (Array32.init
            (fun i_0 => flat_tree.[((W64.to_uint lnode) + i_0)])));
            buf_r <@ __copy_nbytes (buf_r,
            (Array32.init
            (fun i_0 => flat_tree.[((W64.to_uint rnode) + i_0)])));
            (* Erased call to spill *)
            aux <@ __H ((Array32.init
                        (fun i_0 => flat_tree.[((W64.to_uint node_addr) +
                                               i_0)])
                        ),
            pkseed, adrs, buf_l, buf_r);
            flat_tree <-
            (Array16352.init
            (fun i_0 => (if ((W64.to_uint node_addr) <= i_0 < ((W64.to_uint
                                                               node_addr) +
                                                              32)) then 
                        aux.[(i_0 - (W64.to_uint node_addr))] else flat_tree.[
                                                                   i_0]))
            );
            (* Erased call to unspill *)
             _5 <- (init_msf);
          }
        }
        (* Erased call to unspill *)
         _8 <- (init_msf);
        node <- (node + (W32.of_int 1));
      }
      (* Erased call to unspill *)
       _9 <- (init_msf);
      layer <- (layer + (W32.of_int 1));
    }
    (* Erased call to unspill *)
     _10 <- (init_msf);
    root <@ __copy_nbytes (root,
    (Array32.init (fun i_0 => flat_tree.[((W64.to_uint node_addr) + i_0)])));
    return (root, adrs);
  }
  proc __xmss_node (root:W8.t Array32.t, skseed:W8.t Array32.t, i:W32.t,
                    z:W32.t, pkseed:W8.t Array32.t, adrs:W32.t Array8.t) : 
  W8.t Array32.t * W32.t Array8.t = {
    
    root <- root;
    skseed <- skseed;
    i <- i;
    z <- z;
    pkseed <- pkseed;
    adrs <- adrs;
    (root, adrs) <@ xmss_node (root, skseed, i, z, pkseed, adrs);
    root <- root;
    adrs <- adrs;
    return (root, adrs);
  }
  proc xmss_sign (sig_xmss:W8.t Array2400.t, m:W8.t Array32.t,
                  skseed:W8.t Array32.t, idx:W32.t, pkseed:W8.t Array32.t,
                  adrs:W32.t Array8.t) : W8.t Array2400.t * W32.t Array8.t = {
    var offset:W64.t;
    var k:W32.t;
    var j:W32.t;
    var auth_node:W8.t Array32.t;
    var sig_wots:W8.t Array2144.t;
    var  _0:W64.t;
    var  _1:W64.t;
    var  _2:W64.t;
    var  _3:W64.t;
    auth_node <- witness;
    sig_wots <- witness;
    (* Erased call to spill *)
    offset <- (W64.of_int 2144);
    k <- idx;
    k <- (k `^` (W32.of_int 1));
    j <- (W32.of_int 0);
    while ((j \ult (W32.of_int 8))) {
      (* Erased call to spill *)
      auth_node <-
      (Array32.init (fun i => sig_xmss.[((W64.to_uint offset) + i)]));
      (* Erased call to spill *)
      (auth_node, adrs) <@ __xmss_node (auth_node, skseed, k, j, pkseed,
      adrs);
      (* Erased call to unspill *)
       _0 <- (init_msf);
      sig_xmss <-
      (Array2400.init
      (fun i => (if ((W64.to_uint offset) <= i < ((W64.to_uint offset) + 32)) then 
                auth_node.[(i - (W64.to_uint offset))] else sig_xmss.[i]))
      );
      (* Erased call to unspill *)
       _1 <- (init_msf);
      k <- (k `>>` (W8.of_int 1));
      k <- (k `^` (W32.of_int 1));
      offset <- (offset + (W64.of_int 32));
      j <- (j + (W32.of_int 1));
    }
    (* Erased call to unspill *)
     _2 <- (init_msf);
    adrs <@ __adrs_set_type_and_clear (adrs, 0);
    adrs <@ __adrs_set_key_pair_addr (adrs, idx);
    sig_wots <- (Array2144.init (fun i => sig_xmss.[(0 + i)]));
    (* Erased call to spill *)
    (sig_wots, adrs) <@ __wots_sign (sig_wots, m, skseed, pkseed, adrs);
    (* Erased call to unspill *)
     _3 <- (init_msf);
    sig_xmss <-
    (Array2400.init
    (fun i => (if (0 <= i < (0 + 2144)) then sig_wots.[(i - 0)] else 
              sig_xmss.[i]))
    );
    return (sig_xmss, adrs);
  }
  proc __xmss_sign (sig_xmss:W8.t Array2400.t, m:W8.t Array32.t,
                    skseed:W8.t Array32.t, idx:W32.t, pkseed:W8.t Array32.t,
                    adrs:W32.t Array8.t) : W8.t Array2400.t * W32.t Array8.t = {
    
    sig_xmss <- sig_xmss;
    m <- m;
    skseed <- skseed;
    idx <- idx;
    pkseed <- pkseed;
    adrs <- adrs;
    (sig_xmss, adrs) <@ xmss_sign (sig_xmss, m, skseed, idx, pkseed, adrs);
    sig_xmss <- sig_xmss;
    adrs <- adrs;
    return (sig_xmss, adrs);
  }
  proc xmss_pkfromsig (pk_xmss:W8.t Array32.t, idx:W32.t,
                       sig_xmss:W8.t Array2400.t, m:W8.t Array32.t,
                       pkseed:W8.t Array32.t, adrs:W32.t Array8.t) : 
  W8.t Array32.t * W32.t Array8.t = {
    var sig_wots:W8.t Array2144.t;
    var node0:W8.t Array32.t;
    var offset:W64.t;
    var idx_auth:W32.t;
    var k:W32.t;
    var height:W32.t;
    var check_0:W32.t;
    var idx_tree:W32.t;
    var buf0:W8.t Array32.t;
    var buf1:W8.t Array32.t;
    var node1:W8.t Array32.t;
    var  _0:W64.t;
    var  _1:W64.t;
    var  _2:W64.t;
    var  _3:W64.t;
    buf0 <- witness;
    buf1 <- witness;
    node0 <- witness;
    node1 <- witness;
    sig_wots <- witness;
    (* Erased call to spill *)
    adrs <@ __adrs_set_type_and_clear (adrs, 0);
    adrs <@ __adrs_set_key_pair_addr (adrs, idx);
    sig_wots <- (Array2144.init (fun i => sig_xmss.[(0 + i)]));
    (* Erased call to spill *)
    (node0, adrs) <@ __wots_pkfromsig (node0, sig_wots, m, pkseed, adrs);
    (* Erased call to unspill *)
     _0 <- (init_msf);
    adrs <@ __adrs_set_type_and_clear (adrs, 2);
    adrs <@ __adrs_set_tree_index (adrs, idx);
    offset <- (W64.of_int 2144);
    idx_auth <- idx;
    k <- (W32.of_int 0);
    while ((k \ult (W32.of_int 8))) {
      height <- k;
      height <- (height + (W32.of_int 1));
      adrs <@ __adrs_set_tree_height (adrs, height);
      check_0 <- idx_auth;
      check_0 <- (check_0 `&` (W32.of_int 1));
      (* Erased call to spill *)
      if ((check_0 = (W32.of_int 0))) {
        idx_tree <@ __adrs_get_tree_index (adrs);
        idx_tree <- (idx_tree `>>` (W8.of_int 1));
        adrs <@ __adrs_set_tree_index (adrs, idx_tree);
        buf0 <@ __copy_nbytes (buf0, node0);
        buf1 <@ __copy_nbytes (buf1,
        (Array32.init (fun i => sig_xmss.[((W64.to_uint offset) + i)])));
      } else {
        idx_tree <@ __adrs_get_tree_index (adrs);
        idx_tree <- (idx_tree - (W32.of_int 1));
        idx_tree <- (idx_tree `>>` (W8.of_int 1));
        adrs <@ __adrs_set_tree_index (adrs, idx_tree);
        buf0 <@ __copy_nbytes (buf0,
        (Array32.init (fun i => sig_xmss.[((W64.to_uint offset) + i)])));
        buf1 <@ __copy_nbytes (buf1, node0);
      }
      (* Erased call to spill *)
      node1 <@ __H (node1, pkseed, adrs, buf0, buf1);
      (* Erased call to unspill *)
       _1 <- (init_msf);
      node0 <@ __copy_nbytes (node0, node1);
      (* Erased call to unspill *)
       _2 <- (init_msf);
      idx_auth <- (idx_auth `>>` (W8.of_int 1));
      offset <- (offset + (W64.of_int 32));
      k <- (k + (W32.of_int 1));
    }
    (* Erased call to unspill *)
     _3 <- (init_msf);
    pk_xmss <@ __copy_nbytes (pk_xmss, node0);
    return (pk_xmss, adrs);
  }
  proc __xmss_pkfromsig (pk_xmss:W8.t Array32.t, idx:W32.t,
                         sig_xmss:W8.t Array2400.t, m:W8.t Array32.t,
                         pkseed:W8.t Array32.t, adrs:W32.t Array8.t) : 
  W8.t Array32.t * W32.t Array8.t = {
    
    pk_xmss <- pk_xmss;
    idx <- idx;
    sig_xmss <- sig_xmss;
    m <- m;
    pkseed <- pkseed;
    adrs <- adrs;
    (pk_xmss, adrs) <@ xmss_pkfromsig (pk_xmss, idx, sig_xmss, m, pkseed,
    adrs);
    pk_xmss <- pk_xmss;
    adrs <- adrs;
    return (pk_xmss, adrs);
  }
  proc __ht_update_idx (idx_leaf:W32.t, idx_tree:W32.t Array3.t) : W32.t *
                                                                   W32.t Array3.t = {
    var high:W32.t;
    idx_leaf <- idx_tree.[2];
    idx_leaf <- (idx_leaf `&` (W32.of_int ((1 `<<` 8) - 1)));
    idx_tree.[2] <- (idx_tree.[2] `>>` (W8.of_int 8));
    high <- idx_tree.[1];
    high <- (high `<<` (W8.of_int (32 - 8)));
    idx_tree.[2] <- (idx_tree.[2] `|` high);
    idx_tree.[1] <- (idx_tree.[1] `>>` (W8.of_int 8));
    high <- idx_tree.[0];
    high <- (high `<<` (W8.of_int (32 - 8)));
    idx_tree.[1] <- (idx_tree.[1] `|` high);
    idx_tree.[0] <- (idx_tree.[0] `>>` (W8.of_int 8));
    return (idx_leaf, idx_tree);
  }
  proc ht_sign (sig_ht:W8.t Array19200.t, pk_fors:W8.t Array32.t,
                skseed:W8.t Array32.t, pkseed:W8.t Array32.t,
                tree:W32.t Array3.t, leaf:W32.t) : W8.t Array19200.t = {
    var idx_leaf:W32.t;
    var i:int;
    var idx_tree:W32.t Array3.t;
    var adrs:W32.t Array8.t;
    var sig_xmss:W8.t Array2400.t;
    var root:W8.t Array32.t;
    var offset:W64.t;
    var j:W32.t;
    var root_prev:W8.t Array32.t;
    var  _0:W64.t;
    var  _1:W64.t;
    var  _2:W64.t;
    var  _3:W64.t;
    var  _4:W64.t;
    adrs <- witness;
    idx_tree <- witness;
    root <- witness;
    root_prev <- witness;
    sig_xmss <- witness;
    idx_leaf <- leaf;
    i <- 0;
    while ((i < 3)) {
      idx_tree.[i] <- tree.[i];
      i <- (i + 1);
    }
    adrs <@ __adrs_init (adrs);
    adrs <@ __adrs_set_tree_addr (adrs, idx_tree);
    sig_xmss <- (Array2400.init (fun i_0 => sig_ht.[(0 + i_0)]));
    (* Erased call to spill *)
    (sig_xmss, adrs) <@ __xmss_sign (sig_xmss, pk_fors, skseed, idx_leaf,
    pkseed, adrs);
    (* Erased call to declassify *)
    (* Erased call to unspill *)
     _0 <- (init_msf);
    sig_ht <-
    (Array19200.init
    (fun i_0 => (if (0 <= i_0 < (0 + 2400)) then sig_xmss.[(i_0 - 0)] else 
                sig_ht.[i_0]))
    );
    (* Erased call to spill *)
    (root, adrs) <@ __xmss_pkfromsig (root, idx_leaf, sig_xmss, pk_fors,
    pkseed, adrs);
    (* Erased call to unspill *)
     _1 <- (init_msf);
    offset <- (W64.of_int 2400);
    j <- (W32.of_int 1);
    while ((j \ult (W32.of_int 8))) {
      (* Erased call to spill *)
      (idx_leaf, idx_tree) <@ __ht_update_idx (idx_leaf, idx_tree);
      adrs <@ __adrs_set_layer_addr (adrs, j);
      adrs <@ __adrs_set_tree_addr (adrs, idx_tree);
      root_prev <@ __copy_nbytes (root_prev, root);
      sig_xmss <-
      (Array2400.init (fun i_0 => sig_ht.[((W64.to_uint offset) + i_0)]));
      (* Erased call to spill *)
      (sig_xmss, adrs) <@ __xmss_sign (sig_xmss, root_prev, skseed, idx_leaf,
      pkseed, adrs);
      (* Erased call to declassify *)
      (* Erased call to unspill *)
       _2 <- (init_msf);
      sig_ht <-
      (Array19200.init
      (fun i_0 => (if ((W64.to_uint offset) <= i_0 < ((W64.to_uint offset) +
                                                     2400)) then sig_xmss.[
                                                                 (i_0 -
                                                                 (W64.to_uint
                                                                 offset))] else 
                  sig_ht.[i_0]))
      );
      if ((j \ult (W32.of_int (8 - 1)))) {
        (* Erased call to spill *)
        (root, adrs) <@ __xmss_pkfromsig (root, idx_leaf, sig_xmss,
        root_prev, pkseed, adrs);
        (* Erased call to unspill *)
         _3 <- (init_msf);
      } else {
        
      }
      (* Erased call to unspill *)
       _4 <- (init_msf);
      offset <- (offset + (W64.of_int 2400));
      j <- (j + (W32.of_int 1));
    }
    return sig_ht;
  }
  proc __ht_sign (sig_ht:W8.t Array19200.t, pk_fors:W8.t Array32.t,
                  skseed:W8.t Array32.t, pkseed:W8.t Array32.t,
                  tree:W32.t Array3.t, leaf:W32.t) : W8.t Array19200.t = {
    
    sig_ht <- sig_ht;
    pk_fors <- pk_fors;
    skseed <- skseed;
    pkseed <- pkseed;
    tree <- tree;
    leaf <- leaf;
    sig_ht <@ ht_sign (sig_ht, pk_fors, skseed, pkseed, tree, leaf);
    sig_ht <- sig_ht;
    return sig_ht;
  }
  proc ht_verify (pk_fors:W8.t Array32.t, sig_ht:W8.t Array19200.t,
                  pkseed:W8.t Array32.t, tree:W32.t Array3.t, leaf:W32.t,
                  pkroot:W8.t Array32.t) : W64.t = {
    var res_0:W64.t;
    var idx_leaf:W32.t;
    var i:int;
    var idx_tree:W32.t Array3.t;
    var adrs:W32.t Array8.t;
    var sig_xmss:W8.t Array2400.t;
    var root:W8.t Array32.t;
    var offset:W64.t;
    var j:W32.t;
    var root_prev:W8.t Array32.t;
    var res_u8:W8.t;
    var  _0:W64.t;
    var  _1:W64.t;
    var  _2:W64.t;
    var  _3:W64.t;
    adrs <- witness;
    idx_tree <- witness;
    root <- witness;
    root_prev <- witness;
    sig_xmss <- witness;
    (* Erased call to spill *)
    idx_leaf <- leaf;
    i <- 0;
    while ((i < 3)) {
      idx_tree.[i] <- tree.[i];
      i <- (i + 1);
    }
    adrs <@ __adrs_init (adrs);
    adrs <@ __adrs_set_tree_addr (adrs, idx_tree);
    sig_xmss <- (Array2400.init (fun i_0 => sig_ht.[(0 + i_0)]));
    (* Erased call to spill *)
    (root, adrs) <@ __xmss_pkfromsig (root, idx_leaf, sig_xmss, pk_fors,
    pkseed, adrs);
    (* Erased call to unspill *)
     _0 <- (init_msf);
    offset <- (W64.of_int 2400);
    j <- (W32.of_int 1);
    while ((j \ult (W32.of_int 8))) {
      (* Erased call to spill *)
      (idx_leaf, idx_tree) <@ __ht_update_idx (idx_leaf, idx_tree);
      adrs <@ __adrs_set_layer_addr (adrs, j);
      adrs <@ __adrs_set_tree_addr (adrs, idx_tree);
      root_prev <@ __copy_nbytes (root_prev, root);
      sig_xmss <-
      (Array2400.init (fun i_0 => sig_ht.[((W64.to_uint offset) + i_0)]));
      (* Erased call to spill *)
      (root, adrs) <@ __xmss_pkfromsig (root, idx_leaf, sig_xmss, root_prev,
      pkseed, adrs);
      (* Erased call to unspill *)
       _1 <- (init_msf);
      (* Erased call to unspill *)
       _2 <- (init_msf);
      offset <- (offset + (W64.of_int 2400));
      j <- (j + (W32.of_int 1));
    }
    (* Erased call to unspill *)
     _3 <- (init_msf);
    res_u8 <@ __memcmp (pkroot, root);
    res_0 <- (zeroextu64 res_u8);
    return res_0;
  }
  proc __ht_verify (pk_fors:W8.t Array32.t, sig_ht:W8.t Array19200.t,
                    pkseed:W8.t Array32.t, tree:W32.t Array3.t, leaf:W32.t,
                    pkroot:W8.t Array32.t) : W64.t = {
    var res_0:W64.t;
    pk_fors <- pk_fors;
    sig_ht <- sig_ht;
    pkseed <- pkseed;
    tree <- tree;
    leaf <- leaf;
    pkroot <- pkroot;
    res_0 <@ ht_verify (pk_fors, sig_ht, pkseed, tree, leaf, pkroot);
    res_0 <- res_0;
    return res_0;
  }
  proc baseb_fors____base_b (baseb:W32.t Array22.t, input:W8.t Array39.t) : 
  W32.t Array22.t = {
    var in_0:W64.t;
    var bits:W32.t;
    var total:W32.t;
    var in_byte:W32.t;
    var digit:W64.t;
    var out:int;
    var  _0:bool;
    var  _1:bool;
    var  _2:bool;
    var  _3:bool;
    var  _4:bool;
    in_0 <- (W64.of_int 0);
    bits <- (W32.of_int 0);
    total <- (W32.of_int 0);
    out <- 0;
    while ((out < 22)) {
      while ((bits \ult (W32.of_int 14))) {
        total <- (total `<<` (W8.of_int 8));
        in_byte <- (zeroextu32 input.[(W64.to_uint in_0)]);
        total <- (total `|` in_byte);
        in_0 <- (in_0 + (W64.of_int 1));
        bits <- (bits + (W32.of_int 8));
      }
      digit <- (zeroextu64 total);
      bits <- (bits - (W32.of_int 14));
      ( _0,  _1,  _2,  _3,  _4, digit) <- (SHR_64 digit (truncateu8 bits));
      digit <- (digit `&` (W64.of_int (16384 - 1)));
      baseb.[out] <- (truncateu32 digit);
      out <- (out + 1);
    }
    return baseb;
  }
  proc __forest_label (i:W32.t, z:W32.t) : W64.t = {
    var label:W64.t;
    var exp:W32.t;
    var pow:W64.t;
    var imod:W64.t;
    var  _0:bool;
    var  _1:bool;
    var  _2:bool;
    var  _3:bool;
    var  _4:bool;
    var  _5:bool;
    var  _6:bool;
    var  _7:bool;
    var  _8:bool;
    var  _9:bool;
    exp <- (W32.of_int (14 + 1));
    pow <- (W64.of_int 1);
    ( _0,  _1,  _2,  _3,  _4, pow) <- (SHL_64 pow (truncateu8 exp));
    label <- pow;
    exp <- (exp - z);
    pow <- (W64.of_int 1);
    ( _5,  _6,  _7,  _8,  _9, pow) <- (SHL_64 pow (truncateu8 exp));
    label <- (label - pow);
    pow <- (pow `>>` (W8.of_int 1));
    imod <- (zeroextu64 i);
    imod <- (imod \umod pow);
    label <- (label + imod);
    return label;
  }
  proc fors_skgen (sk:W8.t Array32.t, skseed:W8.t Array32.t,
                   pkseed:W8.t Array32.t, adrs:W32.t Array8.t, idx:W32.t) : 
  W8.t Array32.t = {
    var skadrs:W32.t Array8.t;
    var kpa:W32.t;
    skadrs <- witness;
    skadrs <@ __adrs_clone (skadrs, adrs);
    skadrs <@ __adrs_set_type_and_clear (skadrs, 6);
    kpa <@ __adrs_get_key_pair_addr (adrs);
    skadrs <@ __adrs_set_key_pair_addr (skadrs, kpa);
    skadrs <@ __adrs_set_tree_index (skadrs, idx);
    sk <@ __PRF (sk, pkseed, skseed, skadrs);
    return sk;
  }
  proc __fors_skgen (sk:W8.t Array32.t, skseed:W8.t Array32.t,
                     pkseed:W8.t Array32.t, adrs:W32.t Array8.t, idx:W32.t) : 
  W8.t Array32.t = {
    
    sk <- sk;
    skseed <- skseed;
    pkseed <- pkseed;
    adrs <- adrs;
    idx <- idx;
    sk <@ fors_skgen (sk, skseed, pkseed, adrs, idx);
    sk <- sk;
    return sk;
  }
  proc fors_leaves_x4 (leaves:W8.t Array128.t, skseed:W8.t Array32.t,
                       pkseed:W8.t Array32.t, adrs:W32.t Array8.t, idx:W32.t) : 
  W8.t Array128.t = {
    var aux:W8.t Array32.t;
    var j:int;
    var seeds:W8.t Array128.t;
    var zero:W32.t;
    var w67:W32.t Array8.t;
    var skadrs:W32.t Array8.t;
    var kpa:W32.t;
    var sks:W8.t Array128.t;
    var  _0:W64.t;
    seeds <- witness;
    skadrs <- witness;
    sks <- witness;
    w67 <- witness;
    (* Erased call to spill *)
    j <- 0;
    while ((j < 4)) {
      aux <@ __copy_nbytes ((Array32.init (fun i => seeds.[((j * 32) + i)])),
      skseed);
      seeds <-
      (Array128.init
      (fun i => (if ((j * 32) <= i < ((j * 32) + 32)) then aux.[(i -
                                                                (j * 32))] else 
                seeds.[i]))
      );
      j <- (j + 1);
    }
    zero <- (W32.of_int 0);
    j <- 0;
    while ((j < 4)) {
      w67.[(2 * j)] <- zero;
      w67.[((2 * j) + 1)] <- idx;
      idx <- (idx + (W32.of_int 1));
      j <- (j + 1);
    }
    skadrs <@ __adrs_clone (skadrs, adrs);
    skadrs <@ __adrs_set_type_and_clear (skadrs, 6);
    kpa <@ __adrs_get_key_pair_addr (adrs);
    skadrs <@ __adrs_set_key_pair_addr (skadrs, kpa);
    (* Erased call to spill *)
    sks <@ thash_x4_n__thash_x4 (sks, seeds, pkseed, skadrs, w67);
    (* Erased call to unspill *)
     _0 <- (init_msf);
    leaves <@ thash_x4_n__thash_x4 (leaves, sks, pkseed, adrs, w67);
    return leaves;
  }
  proc __fors_leaves_x4 (leaves:W8.t Array128.t, skseed:W8.t Array32.t,
                         pkseed:W8.t Array32.t, adrs:W32.t Array8.t,
                         idx:W32.t) : W8.t Array128.t = {
    
    leaves <- leaves;
    skseed <- skseed;
    pkseed <- pkseed;
    adrs <- adrs;
    idx <- idx;
    leaves <@ fors_leaves_x4 (leaves, skseed, pkseed, adrs, idx);
    leaves <- leaves;
    return leaves;
  }
  proc fors_node (root:W8.t Array32.t, skseed:W8.t Array32.t, i:W32.t,
                  z:W32.t, pkseed:W8.t Array32.t, adrs:W32.t Array8.t) : 
  W8.t Array32.t * W32.t Array8.t = {
    var aux:W8.t Array32.t;
    var node_addr:W64.t;
    var layer:W32.t;
    var exp:W32.t;
    var pow:W64.t;
    var node:W32.t;
    var rightmost:W32.t;
    var lnode_i:W32.t;
    var lnode_z:W32.t;
    var label:W64.t;
    var lnode:W64.t;
    var avail_nodes:W32.t;
    var rnode:W64.t;
    var buf_l:W8.t Array32.t;
    var flat_tree:W8.t Array1048544.t;
    var buf_r:W8.t Array32.t;
    var j:int;
    var w67:W32.t Array8.t;
    var idx:W32.t;
    var children:W8.t Array256.t;
    var parents:W8.t Array128.t;
    var leaves:W8.t Array128.t;
    var  _0:bool;
    var  _1:bool;
    var  _2:bool;
    var  _3:bool;
    var  _4:bool;
    var  _5:W64.t;
    var  _6:W64.t;
    var  _7:W64.t;
    var  _8:W64.t;
    var  _9:W64.t;
    var  _10:W64.t;
    var  _11:W64.t;
    var  _12:W64.t;
    buf_l <- witness;
    buf_r <- witness;
    children <- witness;
    flat_tree <- witness;
    leaves <- witness;
    parents <- witness;
    w67 <- witness;
    (* Erased call to spill *)
    node_addr <- (W64.of_int 0);
    layer <- (W32.of_int 0);
    while ((layer \ule z)) {
      (* Erased call to spill *)
      exp <- z;
      exp <- (exp - layer);
      pow <- (W64.of_int 1);
      ( _0,  _1,  _2,  _3,  _4, pow) <- (SHL_64 pow (truncateu8 exp));
      node <- (truncateu32 pow);
      rightmost <- (truncateu32 pow);
      node <- (node * i);
      rightmost <- (rightmost + node);
      while ((node \ult rightmost)) {
        (* Erased call to spill *)
        if ((layer = (W32.of_int 0))) {
          adrs <@ __adrs_set_tree_height (adrs, layer);
          adrs <@ __adrs_set_tree_index (adrs, node);
          label <@ __forest_label (node, layer);
          node_addr <- label;
          node_addr <- (node_addr * (W64.of_int 32));
          avail_nodes <- rightmost;
          avail_nodes <- (avail_nodes - node);
          if (((W32.of_int 4) \ule avail_nodes)) {
            (* Erased call to spill *)
            leaves <-
            (Array128.init
            (fun i_0 => flat_tree.[((W64.to_uint node_addr) + i_0)]));
            leaves <@ __fors_leaves_x4 (leaves, skseed, pkseed, adrs, node);
            flat_tree <-
            (Array1048544.init
            (fun i_0 => (if ((W64.to_uint node_addr) <= i_0 < ((W64.to_uint
                                                               node_addr) +
                                                              128)) then 
                        leaves.[(i_0 - (W64.to_uint node_addr))] else 
                        flat_tree.[i_0]))
            );
            (* Erased call to unspill *)
             _9 <- (init_msf);
            node <- (node + (W32.of_int 3));
          } else {
            (* Erased call to spill *)
            aux <@ __fors_skgen ((Array32.init
                                 (fun i_0 => flat_tree.[((W64.to_uint
                                                         node_addr) +
                                                        i_0)])
                                 ),
            skseed, pkseed, adrs, node);
            flat_tree <-
            (Array1048544.init
            (fun i_0 => (if ((W64.to_uint node_addr) <= i_0 < ((W64.to_uint
                                                               node_addr) +
                                                              32)) then 
                        aux.[(i_0 - (W64.to_uint node_addr))] else flat_tree.[
                                                                   i_0]))
            );
            (* Erased call to unspill *)
             _7 <- (init_msf);
            (* Erased call to spill *)
            aux <@ __F ((Array32.init
                        (fun i_0 => flat_tree.[((W64.to_uint node_addr) +
                                               i_0)])
                        ),
            pkseed, adrs);
            flat_tree <-
            (Array1048544.init
            (fun i_0 => (if ((W64.to_uint node_addr) <= i_0 < ((W64.to_uint
                                                               node_addr) +
                                                              32)) then 
                        aux.[(i_0 - (W64.to_uint node_addr))] else flat_tree.[
                                                                   i_0]))
            );
            (* Erased call to unspill *)
             _8 <- (init_msf);
          }
        } else {
          lnode_i <- node;
          lnode_i <- (lnode_i * (W32.of_int 2));
          lnode_z <- layer;
          lnode_z <- (lnode_z - (W32.of_int 1));
          label <@ __forest_label (lnode_i, lnode_z);
          lnode <- label;
          lnode <- (lnode * (W64.of_int 32));
          adrs <@ __adrs_set_tree_height (adrs, layer);
          adrs <@ __adrs_set_tree_index (adrs, node);
          label <@ __forest_label (node, layer);
          node_addr <- label;
          node_addr <- (node_addr * (W64.of_int 32));
          avail_nodes <- rightmost;
          avail_nodes <- (avail_nodes - node);
          if (((W32.of_int 4) \ule avail_nodes)) {
            j <- 0;
            while ((j < 4)) {
              w67.[(2 * j)] <- layer;
              idx <- node;
              idx <- (idx + (W32.of_int j));
              w67.[((2 * j) + 1)] <- idx;
              j <- (j + 1);
            }
            (* Erased call to spill *)
            children <-
            (Array256.init
            (fun i_0 => flat_tree.[((W64.to_uint lnode) + i_0)]));
            parents <@ thash_x4_2n__thash_x4 (parents, children, pkseed,
            adrs, w67);
            flat_tree <-
            (Array1048544.init
            (fun i_0 => (if ((W64.to_uint lnode) <= i_0 < ((W64.to_uint 
                                                           lnode) +
                                                          256)) then 
                        children.[(i_0 - (W64.to_uint lnode))] else flat_tree.[
                                                                    i_0]))
            );
            (* Erased call to unspill *)
             _6 <- (init_msf);
            j <- 0;
            while ((j < 4)) {
              aux <@ __copy_nbytes ((Array32.init
                                    (fun i_0 => flat_tree.[((W64.to_uint
                                                            (node_addr +
                                                            (W64.of_int
                                                            (j * 32)))) +
                                                           i_0)])
                                    ),
              (Array32.init (fun i_0 => parents.[((j * 32) + i_0)])));
              flat_tree <-
              (Array1048544.init
              (fun i_0 => (if ((W64.to_uint
                               (node_addr + (W64.of_int (j * 32)))) <= 
                              i_0 < ((W64.to_uint
                                     (node_addr + (W64.of_int (j * 32)))) +
                                    32)) then aux.[(i_0 -
                                                   (W64.to_uint
                                                   (node_addr +
                                                   (W64.of_int (j * 32)))))] else 
                          flat_tree.[i_0]))
              );
              j <- (j + 1);
            }
            node <- (node + (W32.of_int 3));
          } else {
            rnode <- lnode;
            rnode <- (rnode + (W64.of_int 32));
            buf_l <@ __copy_nbytes (buf_l,
            (Array32.init
            (fun i_0 => flat_tree.[((W64.to_uint lnode) + i_0)])));
            buf_r <@ __copy_nbytes (buf_r,
            (Array32.init
            (fun i_0 => flat_tree.[((W64.to_uint rnode) + i_0)])));
            (* Erased call to spill *)
            aux <@ __H ((Array32.init
                        (fun i_0 => flat_tree.[((W64.to_uint node_addr) +
                                               i_0)])
                        ),
            pkseed, adrs, buf_l, buf_r);
            flat_tree <-
            (Array1048544.init
            (fun i_0 => (if ((W64.to_uint node_addr) <= i_0 < ((W64.to_uint
                                                               node_addr) +
                                                              32)) then 
                        aux.[(i_0 - (W64.to_uint node_addr))] else flat_tree.[
                                                                   i_0]))
            );
            (* Erased call to unspill *)
             _5 <- (init_msf);
          }
        }
        (* Erased call to unspill *)
         _10 <- (init_msf);
        node <- (node + (W32.of_int 1));
      }
      (* Erased call to unspill *)
       _11 <- (init_msf);
      layer <- (layer + (W32.of_int 1));
    }
    (* Erased call to unspill *)
     _12 <- (init_msf);
    root <@ __copy_nbytes (root,
    (Array32.init (fun i_0 => flat_tree.[((W64.to_uint node_addr) + i_0)])));
    return (root, adrs);
  }
  proc __fors_node (root:W8.t Array32.t, skseed:W8.t Array32.t, i:W32.t,
                    z:W32.t, pkseed:W8.t Array32.t, adrs:W32.t Array8.t) : 
  W8.t Array32.t * W32.t Array8.t = {
    
    root <- root;
    skseed <- skseed;
    i <- i;
    z <- z;
    pkseed <- pkseed;
    adrs <- adrs;
    (root, adrs) <@ fors_node (root, skseed, i, z, pkseed, adrs);
    root <- root;
    adrs <- adrs;
    return (root, adrs);
  }
  proc fors_sign (sig_fors:W8.t Array10560.t, md:W8.t Array39.t,
                  skseed:W8.t Array32.t, pkseed:W8.t Array32.t,
                  adrs:W32.t Array8.t) : W8.t Array10560.t * W32.t Array8.t = {
    var indices:W32.t Array22.t;
    var offset:W64.t;
    var i:W64.t;
    var idx_leaf:W32.t;
    var node:W8.t Array32.t;
    var s:W32.t;
    var j:W32.t;
    var exp:W32.t;
    var pow:W64.t;
    var idx_sib:W32.t;
    var  _0:W64.t;
    var  _1:W64.t;
    var  _2:W64.t;
    var  _3:bool;
    var  _4:bool;
    var  _5:bool;
    var  _6:bool;
    var  _7:bool;
    var  _8:W64.t;
    var  _9:W64.t;
    indices <- witness;
    node <- witness;
    indices <@ baseb_fors____base_b (indices, md);
    offset <- (W64.of_int 0);
    i <- (W64.of_int 0);
    while ((i \ult (W64.of_int 22))) {
      idx_leaf <- (truncateu32 i);
      idx_leaf <- (idx_leaf `<<` (W8.of_int 14));
      idx_leaf <- (idx_leaf + indices.[(W64.to_uint i)]);
       _0 <- (init_msf);
      node <-
      (Array32.init (fun i_0 => sig_fors.[((W64.to_uint offset) + i_0)]));
      (* Erased call to spill *)
      node <@ __fors_skgen (node, skseed, pkseed, adrs, idx_leaf);
      (* Erased call to unspill *)
       _1 <- (init_msf);
      sig_fors <-
      (Array10560.init
      (fun i_0 => (if ((W64.to_uint offset) <= i_0 < ((W64.to_uint offset) +
                                                     32)) then node.[
                                                               (i_0 -
                                                               (W64.to_uint
                                                               offset))] else 
                  sig_fors.[i_0]))
      );
      offset <- (offset + (W64.of_int 32));
      s <- indices.[(W64.to_uint i)];
       _2 <- (init_msf);
      s <- (s `^` (W32.of_int 1));
      j <- (W32.of_int 0);
      while ((j \ult (W32.of_int 14))) {
        (* Erased call to spill *)
        exp <- (W32.of_int 14);
        exp <- (exp - j);
        pow <- i;
        ( _3,  _4,  _5,  _6,  _7, pow) <- (SHL_64 pow (truncateu8 exp));
        idx_sib <- (truncateu32 pow);
        idx_sib <- (idx_sib + s);
        node <-
        (Array32.init (fun i_0 => sig_fors.[((W64.to_uint offset) + i_0)]));
        (* Erased call to spill *)
        (node, adrs) <@ __fors_node (node, skseed, idx_sib, j, pkseed, adrs);
        (* Erased call to unspill *)
         _8 <- (init_msf);
        sig_fors <-
        (Array10560.init
        (fun i_0 => (if ((W64.to_uint offset) <= i_0 < ((W64.to_uint offset) +
                                                       32)) then node.[
                                                                 (i_0 -
                                                                 (W64.to_uint
                                                                 offset))] else 
                    sig_fors.[i_0]))
        );
        (* Erased call to unspill *)
         _9 <- (init_msf);
        s <- (s `>>` (W8.of_int 1));
        s <- (s `^` (W32.of_int 1));
        offset <- (offset + (W64.of_int 32));
        j <- (j + (W32.of_int 1));
      }
      i <- (i + (W64.of_int 1));
    }
    return (sig_fors, adrs);
  }
  proc __fors_sign (sig_fors:W8.t Array10560.t, md:W8.t Array39.t,
                    skseed:W8.t Array32.t, pkseed:W8.t Array32.t,
                    adrs:W32.t Array8.t) : W8.t Array10560.t * W32.t Array8.t = {
    
    sig_fors <- sig_fors;
    md <- md;
    skseed <- skseed;
    pkseed <- pkseed;
    adrs <- adrs;
    (sig_fors, adrs) <@ fors_sign (sig_fors, md, skseed, pkseed, adrs);
    sig_fors <- sig_fors;
    adrs <- adrs;
    return (sig_fors, adrs);
  }
  proc fors_pkfromsig (pk_fors:W8.t Array32.t, sig_fors:W8.t Array10560.t,
                       md:W8.t Array39.t, pkseed:W8.t Array32.t,
                       adrs:W32.t Array8.t) : W8.t Array32.t * W32.t Array8.t = {
    var inc:int;
    var indices:W32.t Array22.t;
    var seed:W8.t Array32.t;
    var adrs_s:W32.t Array8.t;
    var batch:W64.t;
    var t:W64.t;
    var l:int;
    var kmax:W64.t;
    var g:W32.t;
    var gidx:W32.t Array4.t;
    var off:W64.t;
    var w:int;
    var x:W64.t;
    var leaves_in:W8.t Array128.t;
    var w67:W32.t Array8.t;
    var leaves:W8.t Array128.t;
    var nodes:W8.t Array128.t;
    var j:W32.t;
    var h_0:W32.t;
    var js:W8.t;
    var bit:W32.t;
    var y:W64.t;
    var children:W8.t Array256.t;
    var roots:W8.t Array768.t;
    var forspkadrs:W32.t Array8.t;
    var kpa:W32.t;
    var  _0:W64.t;
    var  _1:W64.t;
    var  _2:W64.t;
    var  _3:bool;
    var  _4:bool;
    var  _5:bool;
    var  _6:bool;
    var  _7:bool;
    var  _8:bool;
    var  _9:bool;
    var  _10:bool;
    var  _11:bool;
    var  _12:bool;
    var  _13:W64.t;
    var  _14:W64.t;
    adrs_s <- witness;
    children <- witness;
    forspkadrs <- witness;
    gidx <- witness;
    indices <- witness;
    leaves <- witness;
    leaves_in <- witness;
    nodes <- witness;
    roots <- witness;
    seed <- witness;
    w67 <- witness;
    (* Erased call to spill *)
    indices <@ baseb_fors____base_b (indices, md);
    seed <@ __copy_nbytes (seed, pkseed);
    adrs_s <@ __adrs_clone (adrs_s, adrs);
    (* Erased call to spill *)
    batch <- (W64.of_int 0);
    while ((batch \ult (W64.of_int (((((22 + 4) - 1) %/ 4) * 4) %/ 4)))) {
      (* Erased call to unspill *)
       _0 <- (init_msf);
      l <- 0;
      while ((l < 4)) {
        t <- batch;
        t <- (t * (W64.of_int 4));
        t <- (t + (W64.of_int l));
        kmax <- (W64.of_int (22 - 1));
        t <- ((kmax \ult t) ? kmax : t);
        g <- (truncateu32 t);
        g <- (g `<<` (W8.of_int 14));
        g <- (g + indices.[(W64.to_uint t)]);
        gidx.[l] <- g;
        off <- t;
        off <- (off * (W64.of_int ((14 + 1) * 32)));
        inc <- (32 %/ 8);
        w <- 0;
        while ((w < inc)) {
          x <-
          (get64_direct (WArray10560.init8 (fun i => sig_fors.[i]))
          (W64.to_uint (off + (W64.of_int (8 * w)))));
          leaves_in <-
          (Array128.init
          (WArray128.get8
          (WArray128.set64_direct (WArray128.init8 (fun i => leaves_in.[i]))
          ((l * 32) + (8 * w)) x)));
          w <- (w + 1);
        }
        w67.[(2 * l)] <- (W32.of_int 0);
        w67.[((2 * l) + 1)] <- g;
        l <- (l + 1);
      }
      (* Erased call to spill *)
      leaves <@ thash_x4_n__thash_x4 (leaves, leaves_in, seed, adrs_s, w67);
      (* Erased call to unspill *)
       _1 <- (init_msf);
      l <- 0;
      while ((l < 4)) {
        inc <- (32 %/ 8);
        w <- 0;
        while ((w < inc)) {
          x <-
          (get64_direct (WArray128.init8 (fun i => leaves.[i]))
          ((l * 32) + (8 * w)));
          nodes <-
          (Array128.init
          (WArray128.get8
          (WArray128.set64_direct (WArray128.init8 (fun i => nodes.[i]))
          ((l * 32) + (8 * w)) x)));
          w <- (w + 1);
        }
        l <- (l + 1);
      }
      j <- (W32.of_int 0);
      while ((j \ult (W32.of_int 14))) {
        (* Erased call to unspill *)
         _2 <- (init_msf);
        h_0 <- j;
        h_0 <- (h_0 + (W32.of_int 1));
        l <- 0;
        while ((l < 4)) {
          t <- batch;
          t <- (t * (W64.of_int 4));
          t <- (t + (W64.of_int l));
          kmax <- (W64.of_int (22 - 1));
          t <- ((kmax \ult t) ? kmax : t);
          off <- t;
          off <- (off * (W64.of_int ((14 + 1) * 32)));
          off <- (off + (W64.of_int 32));
          x <- (zeroextu64 j);
          x <- (x * (W64.of_int 32));
          off <- (off + x);
          g <- gidx.[l];
          js <- (truncateu8 j);
          bit <- g;
          ( _3,  _4,  _5,  _6,  _7, bit) <- (SHR_32 bit js);
          bit <- (bit `&` (W32.of_int 1));
          inc <- (32 %/ 8);
          w <- 0;
          while ((w < inc)) {
            x <-
            (get64_direct (WArray128.init8 (fun i => nodes.[i]))
            ((l * 32) + (8 * w)));
            y <-
            (get64_direct (WArray10560.init8 (fun i => sig_fors.[i]))
            (W64.to_uint (off + (W64.of_int (8 * w)))));
            children <-
            (Array256.init
            (WArray256.get8
            (WArray256.set64_direct (WArray256.init8 (fun i => children.[i]))
            (((2 * l) * 32) + (8 * w)) x)));
            children <-
            (Array256.init
            (WArray256.get8
            (WArray256.set64_direct (WArray256.init8 (fun i => children.[i]))
            ((((2 * l) + 1) * 32) + (8 * w)) y)));
            w <- (w + 1);
          }
          inc <- (32 %/ 8);
          w <- 0;
          while ((w < inc)) {
            x <-
            (get64_direct (WArray256.init8 (fun i => children.[i]))
            (((2 * l) * 32) + (8 * w)));
            y <-
            (get64_direct (WArray256.init8 (fun i => children.[i]))
            ((((2 * l) + 1) * 32) + (8 * w)));
            x <- ((bit <> (W32.of_int 0)) ? y : x);
            y <-
            (get64_direct (WArray128.init8 (fun i => nodes.[i]))
            ((l * 32) + (8 * w)));
            children <-
            (Array256.init
            (WArray256.get8
            (WArray256.set64_direct (WArray256.init8 (fun i => children.[i]))
            (((2 * l) * 32) + (8 * w)) x)));
            x <-
            (get64_direct (WArray256.init8 (fun i => children.[i]))
            ((((2 * l) + 1) * 32) + (8 * w)));
            x <- ((bit <> (W32.of_int 0)) ? y : x);
            children <-
            (Array256.init
            (WArray256.get8
            (WArray256.set64_direct (WArray256.init8 (fun i => children.[i]))
            ((((2 * l) + 1) * 32) + (8 * w)) x)));
            w <- (w + 1);
          }
          w67.[(2 * l)] <- h_0;
          ( _8,  _9,  _10,  _11,  _12, g) <- (SHR_32 g js);
          g <- (g `>>` (W8.of_int 1));
          w67.[((2 * l) + 1)] <- g;
          l <- (l + 1);
        }
        (* Erased call to spill *)
        nodes <@ thash_x4_2n__thash_x4 (nodes, children, seed, adrs_s, w67);
        (* Erased call to unspill *)
         _13 <- (init_msf);
        j <- (j + (W32.of_int 1));
      }
      off <- batch;
      off <- (off * (W64.of_int (4 * 32)));
      l <- 0;
      while ((l < 4)) {
        inc <- (32 %/ 8);
        w <- 0;
        while ((w < inc)) {
          x <-
          (get64_direct (WArray128.init8 (fun i => nodes.[i]))
          ((l * 32) + (8 * w)));
          roots <-
          (Array768.init
          (WArray768.get8
          (WArray768.set64_direct (WArray768.init8 (fun i => roots.[i]))
          (W64.to_uint ((off + (W64.of_int (l * 32))) + (W64.of_int (8 * w)))
          ) x)));
          w <- (w + 1);
        }
        l <- (l + 1);
      }
      batch <- (batch + (W64.of_int 1));
    }
    forspkadrs <@ __adrs_clone (forspkadrs, adrs_s);
    forspkadrs <@ __adrs_set_type_and_clear (forspkadrs, 4);
    kpa <@ __adrs_get_key_pair_addr (adrs_s);
    forspkadrs <@ __adrs_set_key_pair_addr (forspkadrs, kpa);
    (* Erased call to unspill *)
     _14 <- (init_msf);
    pk_fors <@ __T_k (pk_fors, seed, forspkadrs,
    (Array704.init (fun i => roots.[(0 + i)])));
    return (pk_fors, adrs);
  }
  proc __fors_pkfromsig (pk_fors:W8.t Array32.t, sig_fors:W8.t Array10560.t,
                         md:W8.t Array39.t, pkseed:W8.t Array32.t,
                         adrs:W32.t Array8.t) : W8.t Array32.t *
                                                W32.t Array8.t = {
    
    pk_fors <- pk_fors;
    sig_fors <- sig_fors;
    md <- md;
    pkseed <- pkseed;
    adrs <- adrs;
    (pk_fors, adrs) <@ fors_pkfromsig (pk_fors, sig_fors, md, pkseed, adrs);
    pk_fors <- pk_fors;
    adrs <- adrs;
    return (pk_fors, adrs);
  }
  proc __indices_to_regs (tmp_idx_tree:W8.t Array7.t,
                          tmp_idx_leaf:W8.t Array1.t) : W32.t Array3.t *
                                                        W32.t = {
    var idx_tree:W32.t Array3.t;
    var idx_leaf:W32.t;
    var high:W32.t;
    var i:int;
    var byte:W32.t;
    idx_tree <- witness;
    idx_tree.[0] <- (W32.of_int 0);
    idx_tree.[1] <- (W32.of_int 0);
    idx_tree.[2] <- (W32.of_int 0);
    i <- 0;
    while ((i < 7)) {
      idx_tree.[0] <- (idx_tree.[0] `<<` (W8.of_int 8));
      high <- idx_tree.[1];
      high <- (high `>>` (W8.of_int 24));
      idx_tree.[0] <- (idx_tree.[0] `|` high);
      idx_tree.[1] <- (idx_tree.[1] `<<` (W8.of_int 8));
      high <- idx_tree.[2];
      high <- (high `>>` (W8.of_int 24));
      idx_tree.[1] <- (idx_tree.[1] `|` high);
      idx_tree.[2] <- (idx_tree.[2] `<<` (W8.of_int 8));
      byte <- (zeroextu32 tmp_idx_tree.[i]);
      idx_tree.[2] <- (idx_tree.[2] `|` byte);
      i <- (i + 1);
    }
    if (((64 - 8) <= 32)) {
      idx_tree.[0] <- (W32.of_int 0);
      idx_tree.[1] <- (W32.of_int 0);
      idx_tree.[2] <-
      (idx_tree.[2] `&` (W32.of_int ((1 `<<` (64 - 8)) - 1)));
    } else {
      if (((64 - 8) <= 64)) {
        idx_tree.[0] <- (W32.of_int 0);
        idx_tree.[1] <-
        (idx_tree.[1] `&` (W32.of_int ((1 `<<` ((64 - 8) - 32)) - 1)));
      } else {
        idx_tree.[0] <-
        (idx_tree.[0] `&` (W32.of_int ((1 `<<` ((64 - 8) - 64)) - 1)));
      }
    }
    idx_leaf <- (W32.of_int 0);
    i <- 0;
    while ((i < 1)) {
      idx_leaf <- (idx_leaf `<<` (W8.of_int 8));
      byte <- (zeroextu32 tmp_idx_leaf.[i]);
      idx_leaf <- (idx_leaf `|` byte);
      i <- (i + 1);
    }
    idx_leaf <- (idx_leaf `&` (W32.of_int ((1 `<<` 8) - 1)));
    return (idx_tree, idx_leaf);
  }
  proc slh_keygen_internal_ (sk:W8.t Array128.t, pk:W8.t Array64.t,
                             keyrnd:W8.t Array96.t) : W8.t Array128.t *
                                                      W8.t Array64.t * W64.t = {
    var aux:W8.t Array32.t;
    var res_0:W64.t;
    var skseed:W8.t Array32.t;
    var pkseed:W8.t Array32.t;
    var adrs:W32.t Array8.t;
    var layer:W32.t;
    var i:W32.t;
    var z:W32.t;
    var pkroot:W8.t Array32.t;
    var  _0:W64.t;
    adrs <- witness;
    pkroot <- witness;
    pkseed <- witness;
    skseed <- witness;
    aux <@ __copy_nbytes ((Array32.init (fun i_0 => sk.[((0 * 32) + i_0)])),
    (Array32.init (fun i_0 => keyrnd.[((0 * 32) + i_0)])));
    sk <-
    (Array128.init
    (fun i_0 => (if ((0 * 32) <= i_0 < ((0 * 32) + 32)) then aux.[(i_0 -
                                                                  (0 * 32))] else 
                sk.[i_0]))
    );
    aux <@ __copy_nbytes ((Array32.init (fun i_0 => sk.[((1 * 32) + i_0)])),
    (Array32.init (fun i_0 => keyrnd.[((1 * 32) + i_0)])));
    sk <-
    (Array128.init
    (fun i_0 => (if ((1 * 32) <= i_0 < ((1 * 32) + 32)) then aux.[(i_0 -
                                                                  (1 * 32))] else 
                sk.[i_0]))
    );
    aux <@ __copy_nbytes ((Array32.init (fun i_0 => sk.[((2 * 32) + i_0)])),
    (Array32.init (fun i_0 => keyrnd.[((2 * 32) + i_0)])));
    sk <-
    (Array128.init
    (fun i_0 => (if ((2 * 32) <= i_0 < ((2 * 32) + 32)) then aux.[(i_0 -
                                                                  (2 * 32))] else 
                sk.[i_0]))
    );
    aux <@ __copy_nbytes ((Array32.init (fun i_0 => pk.[((0 * 32) + i_0)])),
    (Array32.init (fun i_0 => keyrnd.[((2 * 32) + i_0)])));
    pk <-
    (Array64.init
    (fun i_0 => (if ((0 * 32) <= i_0 < ((0 * 32) + 32)) then aux.[(i_0 -
                                                                  (0 * 32))] else 
                pk.[i_0]))
    );
    skseed <- (Array32.init (fun i_0 => sk.[((0 * 32) + i_0)]));
    pkseed <- (Array32.init (fun i_0 => sk.[((2 * 32) + i_0)]));
    adrs <@ __adrs_init (adrs);
    layer <- (W32.of_int (8 - 1));
    adrs <@ __adrs_set_layer_addr (adrs, layer);
    i <- (W32.of_int 0);
    z <- (W32.of_int 8);
    pkroot <- (Array32.init (fun i_0 => sk.[((3 * 32) + i_0)]));
    (* Erased call to spill *)
    (pkroot, adrs) <@ __xmss_node (pkroot, skseed, i, z, pkseed, adrs);
    (* Erased call to unspill *)
     _0 <- (init_msf);
    sk <-
    (Array128.init
    (fun i_0 => (if ((3 * 32) <= i_0 < ((3 * 32) + 32)) then pkroot.[
                                                             (i_0 - (3 * 32))] else 
                sk.[i_0]))
    );
    aux <@ __copy_nbytes ((Array32.init (fun i_0 => pk.[(32 + i_0)])),
    (Array32.init (fun i_0 => pkroot.[(0 + i_0)])));
    pk <-
    (Array64.init
    (fun i_0 => (if (32 <= i_0 < (32 + 32)) then aux.[(i_0 - 32)] else 
                pk.[i_0]))
    );
    (* Erased call to declassify *)
    res_0 <- (W64.of_int 0);
    return (sk, pk, res_0);
  }
  proc __slh_keygen_internal (sk:W8.t Array128.t, pk:W8.t Array64.t,
                              keyrnd:W8.t Array96.t) : W8.t Array128.t *
                                                       W8.t Array64.t * W64.t = {
    var res_0:W64.t;
    sk <- sk;
    pk <- pk;
    keyrnd <- keyrnd;
    (sk, pk, res_0) <@ slh_keygen_internal_ (sk, pk, keyrnd);
    sk <- sk;
    pk <- pk;
    res_0 <- res_0;
    return (sk, pk, res_0);
  }
  proc slh_sign_internal_ (sig_slh:W8.t Array29792.t, ctx_ptr:W64.t,
                           ctx_len:W64.t, msg_ptr:W64.t, msg_len:W64.t,
                           sk:W8.t Array128.t, addrnd:W8.t Array32.t) : 
  W8.t Array29792.t * W64.t = {
    var res_0:W64.t;
    var adrs:W32.t Array8.t;
    var skprf:W8.t Array32.t;
    var r:W8.t Array32.t;
    var pkseed:W8.t Array32.t;
    var pkroot:W8.t Array32.t;
    var digest:W8.t Array47.t;
    var md:W8.t Array39.t;
    var tmp_idx_tree:W8.t Array7.t;
    var tmp_idx_leaf:W8.t Array1.t;
    var idx_tree:W32.t Array3.t;
    var idx_leaf:W32.t;
    var skseed:W8.t Array32.t;
    var sig_fors:W8.t Array10560.t;
    var pk_fors:W8.t Array32.t;
    var sig_ht:W8.t Array19200.t;
    var  _0:W64.t;
    var  _1:W64.t;
    var  _2:W64.t;
    var  _3:W64.t;
    var  _4:W64.t;
    var  _5:W64.t;
    adrs <- witness;
    digest <- witness;
    idx_tree <- witness;
    md <- witness;
    pk_fors <- witness;
    pkroot <- witness;
    pkseed <- witness;
    r <- witness;
    sig_fors <- witness;
    sig_ht <- witness;
    skprf <- witness;
    skseed <- witness;
    tmp_idx_leaf <- witness;
    tmp_idx_tree <- witness;
    adrs <@ __adrs_init (adrs);
    (* Erased call to spill *)
    skprf <- (Array32.init (fun i => sk.[((1 * 32) + i)]));
    r <- (Array32.init (fun i => sig_slh.[(0 + i)]));
    (* Erased call to spill *)
    r <@ __PRF_msg (r, skprf, addrnd, ctx_ptr, ctx_len, msg_ptr, msg_len);
    (* Erased call to unspill *)
     _0 <- (init_msf);
    sig_slh <-
    (Array29792.init
    (fun i => (if (0 <= i < (0 + 32)) then r.[(i - 0)] else sig_slh.[i])));
    (* Erased call to unspill *)
     _1 <- (init_msf);
    pkseed <- (Array32.init (fun i => sk.[((2 * 32) + i)]));
    pkroot <- (Array32.init (fun i => sk.[((3 * 32) + i)]));
    (* Erased call to declassify *)
    (* Erased call to spill *)
    digest <@ __H_msg (digest, r, pkseed, pkroot, ctx_ptr, ctx_len, msg_ptr,
    msg_len);
    (* Erased call to declassify *)
    (* Erased call to unspill *)
     _2 <- (init_msf);
    md <- (Array39.init (fun i => digest.[(0 + i)]));
    tmp_idx_tree <- (Array7.init (fun i => digest.[(39 + i)]));
    tmp_idx_leaf <- (Array1.init (fun i => digest.[((39 + 7) + i)]));
    (idx_tree, idx_leaf) <@ __indices_to_regs (tmp_idx_tree, tmp_idx_leaf);
    adrs <@ __adrs_set_tree_addr (adrs, idx_tree);
    adrs <@ __adrs_set_type_and_clear (adrs, 3);
    adrs <@ __adrs_set_key_pair_addr (adrs, idx_leaf);
    skseed <- (Array32.init (fun i => sk.[((0 * 32) + i)]));
    sig_fors <- (Array10560.init (fun i => sig_slh.[(32 + i)]));
    (* Erased call to spill *)
    (sig_fors, adrs) <@ __fors_sign (sig_fors, md, skseed, pkseed, adrs);
    (* Erased call to declassify *)
    (* Erased call to unspill *)
     _3 <- (init_msf);
    sig_slh <-
    (Array29792.init
    (fun i => (if (32 <= i < (32 + 10560)) then sig_fors.[(i - 32)] else 
              sig_slh.[i]))
    );
    (* Erased call to spill *)
    (pk_fors, adrs) <@ __fors_pkfromsig (pk_fors, sig_fors, md, pkseed,
    adrs);
    (* Erased call to unspill *)
     _4 <- (init_msf);
    sig_ht <- (Array19200.init (fun i => sig_slh.[((32 + 10560) + i)]));
    (* Erased call to spill *)
    sig_ht <@ __ht_sign (sig_ht, pk_fors, skseed, pkseed, idx_tree,
    idx_leaf);
    (* Erased call to unspill *)
     _5 <- (init_msf);
    sig_slh <-
    (Array29792.init
    (fun i => (if ((32 + 10560) <= i < ((32 + 10560) + 19200)) then sig_ht.[
                                                                    (
                                                                    i -
                                                                    (32 +
                                                                    10560))] else 
              sig_slh.[i]))
    );
    (* Erased call to declassify *)
    res_0 <- (W64.of_int 0);
    return (sig_slh, res_0);
  }
  proc __slh_sign_internal (sig_slh:W8.t Array29792.t, ctx_ptr:W64.t,
                            ctx_len:W64.t, msg_ptr:W64.t, msg_len:W64.t,
                            sk:W8.t Array128.t, addrnd:W8.t Array32.t) : 
  W8.t Array29792.t * W64.t = {
    var res_0:W64.t;
    sig_slh <- sig_slh;
    ctx_ptr <- ctx_ptr;
    ctx_len <- ctx_len;
    msg_ptr <- msg_ptr;
    msg_len <- msg_len;
    sk <- sk;
    addrnd <- addrnd;
    (sig_slh, res_0) <@ slh_sign_internal_ (sig_slh, ctx_ptr, ctx_len,
    msg_ptr, msg_len, sk, addrnd);
    sig_slh <- sig_slh;
    res_0 <- res_0;
    return (sig_slh, res_0);
  }
  proc slh_verify_internal_ (ctx_ptr:W64.t, ctx_len:W64.t, msg_ptr:W64.t,
                             msg_len:W64.t, sig_slh:W8.t Array29792.t,
                             pk:W8.t Array64.t) : W64.t = {
    var res_0:W64.t;
    var adrs:W32.t Array8.t;
    var pkseed:W8.t Array32.t;
    var pkroot:W8.t Array32.t;
    var r:W8.t Array32.t;
    var digest:W8.t Array47.t;
    var md:W8.t Array39.t;
    var tmp_idx_tree:W8.t Array7.t;
    var tmp_idx_leaf:W8.t Array1.t;
    var idx_tree:W32.t Array3.t;
    var idx_leaf:W32.t;
    var sig_fors:W8.t Array10560.t;
    var pk_fors:W8.t Array32.t;
    var  _0:W64.t;
    var  _1:W64.t;
    adrs <- witness;
    digest <- witness;
    idx_tree <- witness;
    md <- witness;
    pk_fors <- witness;
    pkroot <- witness;
    pkseed <- witness;
    r <- witness;
    sig_fors <- witness;
    tmp_idx_leaf <- witness;
    tmp_idx_tree <- witness;
    adrs <@ __adrs_init (adrs);
    pkseed <- (Array32.init (fun i => pk.[((0 * 32) + i)]));
    pkroot <- (Array32.init (fun i => pk.[((1 * 32) + i)]));
    r <- (Array32.init (fun i => sig_slh.[(0 + i)]));
    (* Erased call to spill *)
    digest <@ __H_msg (digest, r, pkseed, pkroot, ctx_ptr, ctx_len, msg_ptr,
    msg_len);
    (* Erased call to declassify *)
    (* Erased call to unspill *)
     _0 <- (init_msf);
    md <- (Array39.init (fun i => digest.[(0 + i)]));
    tmp_idx_tree <- (Array7.init (fun i => digest.[(39 + i)]));
    tmp_idx_leaf <- (Array1.init (fun i => digest.[((39 + 7) + i)]));
    (idx_tree, idx_leaf) <@ __indices_to_regs (tmp_idx_tree, tmp_idx_leaf);
    adrs <@ __adrs_set_tree_addr (adrs, idx_tree);
    adrs <@ __adrs_set_type_and_clear (adrs, 3);
    adrs <@ __adrs_set_key_pair_addr (adrs, idx_leaf);
    sig_fors <- (Array10560.init (fun i => sig_slh.[(32 + i)]));
    (* Erased call to spill *)
    (pk_fors, adrs) <@ __fors_pkfromsig (pk_fors, sig_fors, md, pkseed,
    adrs);
    (* Erased call to unspill *)
     _1 <- (init_msf);
    res_0 <@ __ht_verify (pk_fors,
    (Array19200.init (fun i => sig_slh.[((32 + 10560) + i)])), pkseed,
    idx_tree, idx_leaf, pkroot);
    return res_0;
  }
  proc __slh_verify_internal (ctx_ptr:W64.t, ctx_len:W64.t, msg_ptr:W64.t,
                              msg_len:W64.t, sig_slh:W8.t Array29792.t,
                              pk:W8.t Array64.t) : W64.t = {
    var res_0:W64.t;
    ctx_ptr <- ctx_ptr;
    ctx_len <- ctx_len;
    msg_ptr <- msg_ptr;
    msg_len <- msg_len;
    sig_slh <- sig_slh;
    pk <- pk;
    res_0 <@ slh_verify_internal_ (ctx_ptr, ctx_len, msg_ptr, msg_len,
    sig_slh, pk);
    res_0 <- res_0;
    return res_0;
  }
  proc __slh_dsa_keygen (verification_key:W8.t Array64.t,
                         signing_key:W8.t Array128.t,
                         randomness:W8.t Array96.t) : W8.t Array64.t *
                                                      W8.t Array128.t = {
    var  _0:W64.t;
    var  _1:W64.t;
     _0 <- (init_msf);
    (signing_key, verification_key,  _1) <@ __slh_keygen_internal (signing_key,
    verification_key, randomness);
    return (verification_key, signing_key);
  }
  proc __slh_dsa_sign (signature:W8.t Array29792.t,
                       signing_key:W8.t Array128.t, context:W64.t Array2.t,
                       message_pointer:int, message_size:int,
                       randomness:W8.t Array32.t) : W8.t Array29792.t * W64.t = {
    var result:W64.t;
    var ctx_ptr:W64.t;
    var ctx_len:W64.t;
    var msg_ptr:W64.t;
    var msg_len:W64.t;
    var  _0:W64.t;
    var  _1:W64.t;
     _0 <- (init_msf);
    ctx_ptr <- context.[0];
    ctx_len <- context.[1];
    msg_ptr <- (W64.of_int message_pointer);
    msg_len <- (W64.of_int message_size);
     _1 <- (init_msf);
    if ((ctx_len \ule (W64.of_int 255))) {
      (signature, result) <@ __slh_sign_internal (signature, ctx_ptr,
      ctx_len, msg_ptr, msg_len, signing_key, randomness);
    } else {
      result <- (W64.of_int (- 1));
    }
    return (signature, result);
  }
  proc __slh_dsa_verify (verification_key:W8.t Array64.t,
                         context:W64.t Array2.t, message_pointer:int,
                         message_size:int, signature:W8.t Array29792.t) : 
  W64.t = {
    var result:W64.t;
    var ctx_ptr:W64.t;
    var ctx_len:W64.t;
    var msg_ptr:W64.t;
    var msg_len:W64.t;
    var  _0:W64.t;
    var  _1:W64.t;
     _0 <- (init_msf);
    ctx_ptr <- context.[0];
    ctx_len <- context.[1];
    msg_ptr <- (W64.of_int message_pointer);
    msg_len <- (W64.of_int message_size);
     _1 <- (init_msf);
    if ((ctx_len \ule (W64.of_int 255))) {
      result <@ __slh_verify_internal (ctx_ptr, ctx_len, msg_ptr, msg_len,
      signature, verification_key);
    } else {
      result <- (W64.of_int (- 1));
    }
    return result;
  }
}.
