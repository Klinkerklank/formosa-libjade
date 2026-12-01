# Multi-backend KAT + benchmark harness.
#
# Each backend builds to _build/<backend>_<scheme>.so exposing the common
# derand ABI (adapters/common_abi.h); FIPS 202 is one library for every
# function, _build/jasmin_fips202.so, exposing the C API of JKCP.h. Backends
# are x86-64 + AVX2: on Apple Silicon they cross-build but only run on an
# x86-64 + AVX2 host.

CC      ?= cc
PYTHON  ?= python3
BUILD   ?= _build

UNAME_S := $(shell uname -s)
ifeq ($(UNAME_S),Darwin)
  XARCH ?= -arch x86_64
else
  XARCH ?=
endif

# The backend libraries are shared objects, loaded by dlopen. On ELF, PIC code
# calls the global functions through the PLT and reads the global data through
# the GOT, as another library could interpose them: the C backends, whose
# functions span several files or call their assembly, would pay for it,
# Jasmin's single assembly file would not. -Bsymbolic binds these references
# inside the library at link time (the linker turns them into direct calls and
# addresses), as in a static link. Mach-O binds them so already.
ifeq ($(UNAME_S),Darwin)
  LINKFLAGS ?=
else
  LINKFLAGS ?= -fno-semantic-interposition -Wl,-Bsymbolic
endif
# The instruction set of the AVX2 backends: the x86-64-v3 level (AVX2, BMI1/2,
# LZCNT, POPCNT, MOVBE, FMA). The portable-C backend (pqcrystals-ref) keeps
# the default one.
ISAFLAGS ?= -march=x86-64-v3

ADAPTERS := adapters
SRC_BUILD := ../src/_build
MLKN := third_party/mlkem-native/mlkem
MLDN := third_party/mldsa-native/mldsa
KREF := third_party/kyber/ref
DREF := third_party/dilithium/ref
KAVX := third_party/kyber/avx2
DAVX := third_party/dilithium/avx2

# ---- backend library sets (<backend>_<scheme>.so) ------------------------
# jasmin: only the parameter sets present in src/, discovered from
# src/mlkem/avx2/sct/<set>/jmlkem.jazz, src/mldsa/avx2/sct/<set>/mldsa.jazz and
# src/slhdsa/avx2/sct/<set>/slhdsa.jazz.
JASMIN_KEM := $(patsubst ../src/mlkem/avx2/sct/%/jmlkem.jazz,$(BUILD)/jasmin_mlkem%.so,\
                $(wildcard ../src/mlkem/avx2/sct/*/jmlkem.jazz))
JASMIN_SIG := $(patsubst ../src/mldsa/avx2/sct/%/mldsa.jazz,$(BUILD)/jasmin_mldsa%.so,\
                $(wildcard ../src/mldsa/avx2/sct/*/mldsa.jazz))
JASMIN_SLHDSA := $(patsubst ../src/slhdsa/avx2/sct/%/slhdsa.jazz,$(BUILD)/jasmin_slhdsa%.so,\
                $(wildcard ../src/slhdsa/avx2/sct/*/slhdsa.jazz))
# FIPS 202: one library with both JKCP programs (single lane and 4-way), whose
# exports are the C API of src/include/JKCP.h (no shim)
JASMIN_FIPS202 := $(if $(wildcard ../src/fips202/ref/JKCP.jazz),$(BUILD)/jasmin_fips202.so)
# native reference libraries: all parameter sets.
MLKN_KEM   := $(BUILD)/mlkem-native_mlkem512.so \
              $(BUILD)/mlkem-native_mlkem768.so \
              $(BUILD)/mlkem-native_mlkem1024.so
MLDN_SIG   := $(BUILD)/mldsa-native_mldsa44.so \
              $(BUILD)/mldsa-native_mldsa65.so \
              $(BUILD)/mldsa-native_mldsa87.so
# pq-crystals, all parameter sets: `pqcrystals` from the avx2 tree,
# `pqcrystals-ref` from the portable-C ref tree.
PQC_KEM    := $(BUILD)/pqcrystals_mlkem512.so \
              $(BUILD)/pqcrystals_mlkem768.so \
              $(BUILD)/pqcrystals_mlkem1024.so
PQC_SIG    := $(BUILD)/pqcrystals_mldsa44.so \
              $(BUILD)/pqcrystals_mldsa65.so \
              $(BUILD)/pqcrystals_mldsa87.so
PQCR_KEM   := $(BUILD)/pqcrystals-ref_mlkem512.so \
              $(BUILD)/pqcrystals-ref_mlkem768.so \
              $(BUILD)/pqcrystals-ref_mlkem1024.so
PQCR_SIG   := $(BUILD)/pqcrystals-ref_mldsa44.so \
              $(BUILD)/pqcrystals-ref_mldsa65.so \
              $(BUILD)/pqcrystals-ref_mldsa87.so
# sphincsplus (SLH-DSA), all parameter sets: `sphincsplus` from the sha2-avx2
# and shake-avx2 trees, `sphincsplus-ref` from the portable-C ref tree.
SPX_SHA2_SETS  := sha2128s sha2128f sha2192s sha2192f sha2256s sha2256f
SPX_SHAKE_SETS := shake128s shake128f shake192s shake192f shake256s shake256f
SPX_SHA2_SIG   := $(SPX_SHA2_SETS:%=$(BUILD)/sphincsplus_slhdsa%.so)
SPX_SHAKE_SIG  := $(SPX_SHAKE_SETS:%=$(BUILD)/sphincsplus_slhdsa%.so)
SPXR_SHA2_SIG  := $(SPX_SHA2_SETS:%=$(BUILD)/sphincsplus-ref_slhdsa%.so)
SPXR_SHAKE_SIG := $(SPX_SHAKE_SETS:%=$(BUILD)/sphincsplus-ref_slhdsa%.so)

# the libraries of each backend (BACKENDS names them)
LIBS_jasmin         := $(JASMIN_KEM) $(JASMIN_SIG) $(JASMIN_SLHDSA) $(JASMIN_FIPS202)
LIBS_mlkem-native   := $(MLKN_KEM)
LIBS_mldsa-native   := $(MLDN_SIG)
LIBS_pqcrystals     := $(PQC_KEM) $(PQC_SIG)
LIBS_pqcrystals-ref := $(PQCR_KEM) $(PQCR_SIG)
LIBS_sphincsplus     := $(SPX_SHA2_SIG) $(SPX_SHAKE_SIG)
LIBS_sphincsplus-ref := $(SPXR_SHA2_SIG) $(SPXR_SHAKE_SIG)

LIBS := $(foreach b,jasmin mlkem-native mldsa-native pqcrystals pqcrystals-ref \
                    sphincsplus sphincsplus-ref,$(LIBS_$(b)))

.PHONY: libs clean
libs: $(LIBS)

$(BUILD):
	mkdir -p $@

# ---- jasmin backend: shim + the Jasmin-generated .s ----------------------
$(SRC_BUILD)/%.s:
	$(MAKE) -C ../src _build/$*.s

$(BUILD)/jasmin_mlkem%.so: $(ADAPTERS)/jasmin/kem_shim.c $(SRC_BUILD)/mlkem%_avx2.s | $(BUILD)
	$(CC) $(XARCH) -O2 -fPIC -shared $(LINKFLAGS) -I$(ADAPTERS) \
	    -DJASMIN_KEM_NS=jade_kem_mlkem_mlkem$*_amd64_avx2 -o $@ $^

$(BUILD)/jasmin_mldsa%.so: $(ADAPTERS)/jasmin/sig_shim.c $(SRC_BUILD)/mldsa%_avx2.s | $(BUILD)
	$(CC) $(XARCH) -O2 -fPIC -shared $(LINKFLAGS) -I$(ADAPTERS) \
	    -DJASMIN_SIG_NS=ml_dsa_$* -o $@ $^

$(SRC_BUILD)/slhdsa%_avx2.s:
	$(MAKE) -C ../src _build/slhdsa$*_avx2.s

$(BUILD)/jasmin_slhdsa%.so: $(ADAPTERS)/jasmin/sig_shim.c $(SRC_BUILD)/slhdsa%_avx2.s | $(BUILD)
	$(CC) $(XARCH) -O2 -fPIC -shared $(LINKFLAGS) -I$(ADAPTERS) \
	    -DJASMIN_SIG_NS=slh_dsa_$* -o $@ $^

$(BUILD)/jasmin_fips202.so: $(SRC_BUILD)/fips202x1_avx2.s $(SRC_BUILD)/fips202x4_avx2.s | $(BUILD)
	$(CC) $(XARCH) -O2 -fPIC -shared -o $@ $^

# ---- mlkem-native backend: shim + monolithic source + asm, AVX2 backend --
# mlkem_native_asm.S bundles the x86_64 backend assembly; NO_RANDOMIZED_API
# drops the non-derand keypair/enc (and their randombytes dependency).
MLKN_FLAGS := $(ISAFLAGS) \
              -DMLK_CONFIG_USE_NATIVE_BACKEND_ARITH \
              -DMLK_CONFIG_USE_NATIVE_BACKEND_FIPS202 \
              -DMLK_CONFIG_NO_RANDOMIZED_API
MLKN_SRC := $(ADAPTERS)/mlkem-native/kem_shim.c \
            $(MLKN)/mlkem_native.c $(MLKN)/mlkem_native_asm.S

$(BUILD)/mlkem-native_mlkem%.so: $(MLKN_SRC) | $(BUILD)
	$(CC) $(XARCH) -O3 -fomit-frame-pointer -fPIC -shared $(LINKFLAGS) \
	    $(MLKN_FLAGS) -DMLK_CONFIG_PARAMETER_SET=$* \
	    -DMLK_CONFIG_NAMESPACE_PREFIX=mlkn$* \
	    -I$(MLKN) -I$(ADAPTERS) -o $@ $(MLKN_SRC)

# ---- mldsa-native backend: shim + monolithic source + asm, AVX2 backend --
MLDN_FLAGS := $(ISAFLAGS) \
              -DMLD_CONFIG_USE_NATIVE_BACKEND_ARITH \
              -DMLD_CONFIG_USE_NATIVE_BACKEND_FIPS202 \
              -DMLD_CONFIG_NO_RANDOMIZED_API
MLDN_SRC := $(ADAPTERS)/mldsa-native/sig_shim.c \
            $(MLDN)/mldsa_native.c $(MLDN)/mldsa_native_asm.S

$(BUILD)/mldsa-native_mldsa%.so: $(MLDN_SRC) | $(BUILD)
	$(CC) $(XARCH) -O3 -fomit-frame-pointer -fPIC -shared $(LINKFLAGS) \
	    $(MLDN_FLAGS) -DMLD_CONFIG_PARAMETER_SET=$* \
	    -DMLD_CONFIG_NAMESPACE_PREFIX=mldn$* \
	    -I$(MLDN) -I$(ADAPTERS) -o $@ $(MLDN_SRC)

# ---- pq-crystals backends -------------------------------------------------
# Kyber exposes the derand supercop API directly. Dilithium has no derand
# keypair, so sig_shim.c supplies its own randombytes (the tree's is excluded)
# to feed keygen the seed; signing uses the *_internal entry points. The shims
# include "kem.h"/"sign.h", so the same source builds against both the ref and
# avx2 trees.
SHK := adapters/pqcrystals/kem_shim.c
SHS := adapters/pqcrystals/sig_shim.c

# avx2 source lists (hand-written .S + keccak4x; see upstream Makefiles)
KAVX_SRC := $(addprefix $(KAVX)/,kem.c indcpa.c polyvec.c poly.c fq.S shuffle.S \
            ntt.S invntt.S basemul.S consts.c rejsample.c cbd.c verify.c \
            fips202.c fips202x4.c symmetric-shake.c randombytes.c \
            keccak4x/KeccakP-1600-times4-SIMD256.c)
DAVX_SRC := $(addprefix $(DAVX)/,sign.c packing.c polyvec.c poly.c ntt.S invntt.S \
            pointwise.S shuffle.S consts.c rejsample.c rounding.c fips202.c \
            fips202x4.c f1600x4.S symmetric-shake.c)
# portable C source lists (no asm)
KREF_SRC := $(wildcard $(KREF)/*.c)
DREF_SRC := $(filter-out %/randombytes.c,$(wildcard $(DREF)/*.c))

AVX2FLAGS := $(ISAFLAGS) -Wl,-z,noexecstack

# scheme -> KYBER_K / DILITHIUM_MODE (shared by both variants)
$(BUILD)/pqcrystals_mlkem512.so $(BUILD)/pqcrystals-ref_mlkem512.so:   KYBER_K := 2
$(BUILD)/pqcrystals_mlkem768.so $(BUILD)/pqcrystals-ref_mlkem768.so:   KYBER_K := 3
$(BUILD)/pqcrystals_mlkem1024.so $(BUILD)/pqcrystals-ref_mlkem1024.so: KYBER_K := 4
$(BUILD)/pqcrystals_mldsa44.so $(BUILD)/pqcrystals-ref_mldsa44.so: DILITHIUM_MODE := 2
$(BUILD)/pqcrystals_mldsa65.so $(BUILD)/pqcrystals-ref_mldsa65.so: DILITHIUM_MODE := 3
$(BUILD)/pqcrystals_mldsa87.so $(BUILD)/pqcrystals-ref_mldsa87.so: DILITHIUM_MODE := 5

# avx2 variant (the `pqcrystals` backend)
$(PQC_KEM): $(BUILD)/pqcrystals_mlkem%.so: $(SHK) $(KAVX_SRC) | $(BUILD)
	$(CC) $(XARCH) -O3 -fomit-frame-pointer $(AVX2FLAGS) -fPIC -shared $(LINKFLAGS) \
	    -DKYBER_K=$(KYBER_K) -I$(KAVX) -Iadapters -o $@ $(SHK) $(KAVX_SRC)
$(PQC_SIG): $(BUILD)/pqcrystals_mldsa%.so: $(SHS) $(DAVX_SRC) | $(BUILD)
	$(CC) $(XARCH) -O3 -fomit-frame-pointer $(AVX2FLAGS) -fPIC -shared $(LINKFLAGS) \
	    -DDILITHIUM_MODE=$(DILITHIUM_MODE) -I$(DAVX) -Iadapters -o $@ $(SHS) $(DAVX_SRC)

# portable-C variant (the `pqcrystals-ref` backend)
$(PQCR_KEM): $(BUILD)/pqcrystals-ref_mlkem%.so: $(SHK) $(KREF_SRC) | $(BUILD)
	$(CC) $(XARCH) -O3 -fomit-frame-pointer -fPIC -shared $(LINKFLAGS) \
	    -DKYBER_K=$(KYBER_K) -I$(KREF) -Iadapters -o $@ $(SHK) $(KREF_SRC)
$(PQCR_SIG): $(BUILD)/pqcrystals-ref_mldsa%.so: $(SHS) $(DREF_SRC) | $(BUILD)
	$(CC) $(XARCH) -O3 -fomit-frame-pointer -fPIC -shared $(LINKFLAGS) \
	    -DDILITHIUM_MODE=$(DILITHIUM_MODE) -I$(DREF) -Iadapters -o $@ $(SHS) $(DREF_SRC)

# ---- sphincsplus backends (SLH-DSA) ---------------------------------------
# The bas/fips205 branch of sphincs/sphincsplus (FIPS 205: the context string,
# deterministic signing). One parameter set per build, -DPARAMS naming the
# header ref/params/params-<PARAMS>.h; the shim includes "api.h", so the same
# source builds against all three trees. Source lists as in the upstream
# Makefiles, with our own flags (no -march=native, no -flto) as for the other
# backends.
SPX     := third_party/sphincsplus
SPXS    := adapters/sphincsplus/sig_shim.c
# sha2128s -> sphincs-sha2-128s, shake256f -> sphincs-shake-256f
spx_params = sphincs-$(subst shake,shake-,$(subst sha2,sha2-,$(1)))

SPXR_SRC       := $(addprefix $(SPX)/ref/,address.c randombytes.c merkle.c wots.c \
                  wotsx1.c utils.c utilsx1.c fors.c sign.c)
SPXR_SHA2_SRC  := $(SPXR_SRC) $(addprefix $(SPX)/ref/,sha2.c hash_sha2.c thash_sha2_simple.c)
SPXR_SHAKE_SRC := $(SPXR_SRC) $(addprefix $(SPX)/ref/,fips202.c hash_shake.c \
                  thash_shake_simple.c)
SPX_SHA2_SRC   := $(addprefix $(SPX)/sha2-avx2/,hash_sha2.c hash_sha2x8.c \
                  thash_sha2_simple.c thash_sha2_simplex8.c sha2.c sha256x8.c sha512x4.c \
                  sha256avx.c address.c randombytes.c merkle.c wots.c utils.c utilsx8.c \
                  fors.c sign.c)
SPX_SHAKE_SRC  := $(addprefix $(SPX)/shake-avx2/,hash_shake.c hash_shakex4.c \
                  thash_shake_simple.c thash_shake_simplex4.c address.c randombytes.c \
                  merkle.c wots.c utils.c utilsx4.c fors.c sign.c fips202.c fips202x4.c \
                  keccak4x/KeccakP-1600-times4-SIMD256.c)

SPXFLAGS = -O3 -fomit-frame-pointer -std=c99 -fPIC -shared $(LINKFLAGS) -DPARAMS=$(call spx_params,$*)

# avx2 variant (the `sphincsplus` backend)
$(SPX_SHA2_SIG): $(BUILD)/sphincsplus_slhdsa%.so: $(SPXS) $(SPX_SHA2_SRC) | $(BUILD)
	$(CC) $(XARCH) $(SPXFLAGS) $(AVX2FLAGS) -I$(SPX)/sha2-avx2 -Iadapters \
	    -o $@ $(SPXS) $(SPX_SHA2_SRC)
$(SPX_SHAKE_SIG): $(BUILD)/sphincsplus_slhdsa%.so: $(SPXS) $(SPX_SHAKE_SRC) | $(BUILD)
	$(CC) $(XARCH) $(SPXFLAGS) $(AVX2FLAGS) -I$(SPX)/shake-avx2 -Iadapters \
	    -o $@ $(SPXS) $(SPX_SHAKE_SRC)

# portable-C variant (the `sphincsplus-ref` backend)
$(SPXR_SHA2_SIG): $(BUILD)/sphincsplus-ref_slhdsa%.so: $(SPXS) $(SPXR_SHA2_SRC) | $(BUILD)
	$(CC) $(XARCH) $(SPXFLAGS) -I$(SPX)/ref -Iadapters -o $@ $(SPXS) $(SPXR_SHA2_SRC)
$(SPXR_SHAKE_SIG): $(BUILD)/sphincsplus-ref_slhdsa%.so: $(SPXS) $(SPXR_SHAKE_SRC) | $(BUILD)
	$(CC) $(XARCH) $(SPXFLAGS) -I$(SPX)/ref -Iadapters -o $@ $(SPXS) $(SPXR_SHAKE_SRC)

# ---- drivers (x86-64 + AVX2 host only) -----------------------------------
DLLIB := $(if $(filter Darwin,$(UNAME_S)),,-ldl)

$(BUILD)/bench: bench.c | $(BUILD)
	$(CC) $(XARCH) -O2 -o $@ bench.c $(DLLIB)

comma := ,
empty :=
space := $(empty) $(empty)

VECTORS  ?= $(wildcard vectors/*.json)
BACKENDS ?= jasmin mlkem-native
SCHEME   ?= ML-KEM-768
N        ?= 100
SCHEME_BASE = $(shell echo $(SCHEME) | tr -d '-' | tr 'A-Z' 'a-z')
# SLH-DSA schemes are named <PRIMITIVE>-<set>, as scripts/checks.py passes them
ALL_SCHEMES ?= ML-KEM-512 ML-KEM-768 ML-KEM-1024 ML-DSA-44 ML-DSA-65 ML-DSA-87 \
               SLH-DSA-sha2128s SLH-DSA-sha2128f SLH-DSA-sha2192s SLH-DSA-sha2192f SLH-DSA-sha2256s SLH-DSA-sha2256f \
               SLH-DSA-shake128s SLH-DSA-shake128f SLH-DSA-shake192s SLH-DSA-shake192f SLH-DSA-shake256s SLH-DSA-shake256f
# memcheck also covers FIPS 202 (JKCP), which the cycle benchmark does not
MEMCHECK_SCHEMES ?= $(ALL_SCHEMES) FIPS-202

REPORT  ?= bench.md
# machine-readable report (aggregated results + run metadata) next to REPORT
REPORT_JSON ?= bench.json
# bench-all passes over every (scheme, backend); each pass runs them all in
# turn, so slow drift (temperature, frequency) hits every backend alike, and
# the report gives the spread of the per-pass medians
REPS    ?= 5
# extra run metadata for the JSON report, as KEY=VALUE words (e.g. runner=...)
META    ?=
# backend(s) excluded from the report; override with EXCLUDE= to include all
EXCLUDE ?= pqcrystals-ref
# backend(s) not timed at all by bench and bench-all (still built, so `test`
# runs their KATs): the portable-C SLH-DSA reference, whose slow signing would
# dominate the run time; override with BENCH_SKIP= to time every backend
BENCH_SKIP ?= sphincsplus-ref
# the libraries of scheme $(1) (as in the file names) of the backends not in BENCH_SKIP
bench_libs = $(filter-out $(foreach b,$(BENCH_SKIP),$(BUILD)/$(b)_%),$(wildcard $(BUILD)/*_$(1).so))
# report only schemes containing this backend; REQUIRE= reports every scheme
REQUIRE ?= jasmin

# Pin the bench to one core: avoids scheduler migration, and on hybrid CPUs
# (Intel P/E, ARM big.LITTLE) keeps every backend on the same core type. Default
# is the highest-max-MHz core (a P-core on hybrid parts); override with CPU=<id>
# or disable with CPU=. Pinning fixes migration, not frequency scaling -- for
# stable cycles also set the performance governor and disable turbo (needs root).
CPU ?= $(shell lscpu -e=CPU,MAXMHZ 2>/dev/null | awk 'NR>1 && $$2+0>=m {m=$$2+0; c=$$1} END{print c}')
PIN := $(if $(and $(CPU),$(shell command -v taskset)),taskset -c $(CPU) ,)

.PHONY: bench-bin test memcheck compare bench bench-all report
bench-bin: $(BUILD)/bench

# KAT: run each backend over the vector files
test: $(foreach b,$(BACKENDS),$(LIBS_$(b)))
	@for b in $(BACKENDS); do echo "== $$b =="; $(PYTHON) kat.py --backend $$b $(VECTORS) || exit $$?; done

# memory safety of the jasmin libraries under Valgrind's memcheck
# (memcheck.c: exact-size heap buffers, initialised outputs); VALGRIND=
# runs the driver alone
VALGRIND ?= valgrind --error-exitcode=1 --track-origins=yes --leak-check=no -q

$(BUILD)/memcheck: memcheck.c FORCE | $(BUILD)
	$(CC) $(XARCH) -O1 -g $(if $(VALGRIND),-DWITH_VALGRIND) -o $@ memcheck.c $(DLLIB)

.PHONY: FORCE
FORCE:

memcheck: $(LIBS_jasmin) $(BUILD)/memcheck
	@for s in $(MEMCHECK_SCHEMES); do \
	   sb=$$(echo $$s | tr -d '-' | tr 'A-Z' 'a-z'); \
	   $(VALGRIND) $(BUILD)/memcheck $$s $(BUILD)/jasmin_$$sb.so || exit 1; \
	 done

# differential agreement across backends for one scheme
compare: libs
	$(PYTHON) compare.py --scheme $(SCHEME) --backends $(subst $(space),$(comma),$(BACKENDS)) -n $(N)

# cycle benchmark for one scheme: one process per built backend library
bench: libs $(BUILD)/bench
	@echo "$(SCHEME) (median cycles over $${BENCH_ITERS:-10000} iters$(if $(PIN), on cpu $(CPU))):"
	@for so in $(call bench_libs,$(SCHEME_BASE)); do $(PIN)$(BUILD)/bench $(SCHEME) $$so; done

# machine-readable (CSV) benchmark over every scheme x its built backends,
# one process per (scheme, backend), REPS interleaved passes
bench-all: libs $(BUILD)/bench
	@echo "rep,scheme,backend,operation,median_cycles"
	@for r in $$(seq 1 $(REPS)); do \
	   for s in $(ALL_SCHEMES); do \
	     sb=$$(echo $$s | tr -d '-' | tr 'A-Z' 'a-z'); \
	     for so in $(BUILD)/*_$$sb.so; do \
	       case " $(BENCH_SKIP) " in *" $$(basename $$so _$$sb.so) "*) continue;; esac; \
	       out=$$(BENCH_FORMAT=csv $(PIN)$(BUILD)/bench $$s $$so) || exit $$?; \
	       printf '%s\n' "$$out" | sed "s/^/$$r,/"; \
	     done; \
	   done; \
	done

# render a fresh bench-all into a Markdown report (tables + Mermaid charts)
# and its JSON counterpart (REPORT_JSON).
# Versions are read from the pinned submodule revisions and the jasmin compiler.
gitver = $$(git -C $(1) describe --tags --always --dirty 2>/dev/null || echo '?')
# turbo (frequency above the base clock, which varies with the load): off, on or
# unknown, from intel_pstate (no_turbo) or the cpufreq boost switch
SYSCPU ?= /sys/devices/system/cpu
turbo = $$(if [ -r $(SYSCPU)/intel_pstate/no_turbo ]; then \
	     [ "$$(cat $(SYSCPU)/intel_pstate/no_turbo)" = 1 ] && echo off || echo on; \
	   elif [ -r $(SYSCPU)/cpufreq/boost ]; then \
	     [ "$$(cat $(SYSCPU)/cpufreq/boost)" = 0 ] && echo off || echo on; \
	   else echo unknown; fi)
report: libs $(BUILD)/bench
	@$(MAKE) --no-print-directory -s bench-all > $(BUILD)/bench.csv
	@$(PYTHON) report.py $(if $(EXCLUDE),$(addprefix --exclude ,$(EXCLUDE))) \
	        --require '$(REQUIRE)' \
	        --version "CPU=$$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2- | sed 's/^ *//')" \
	        --version "pinned core=$(if $(PIN),$(CPU),none)" \
	        --version "freq governor=$$(cat $(SYSCPU)/cpu$(if $(PIN),$(CPU),0)/cpufreq/scaling_governor 2>/dev/null || echo unknown)" \
	        --version "turbo=$(turbo)" \
	        --version "jasminc=$$(jasminc -version 2>/dev/null | head -1)" \
	        --version "cc=$$($(CC) --version 2>/dev/null | head -1)" \
	        --version "mlkem-native=$(call gitver,$(MLKN)/..)" \
	        --version "mldsa-native=$(call gitver,$(MLDN)/..)" \
	        --version "pq-crystals/kyber=$(call gitver,$(KREF)/..)" \
	        --version "pq-crystals/dilithium=$(call gitver,$(DREF)/..)" \
	        --version "sphincsplus=$(call gitver,$(SPX))" \
	        --meta "reps=$(REPS)" --meta "iters=$${BENCH_ITERS:-10000}" \
	        $(addprefix --meta ,$(META)) \
	        --json $(REPORT_JSON) -o $(REPORT) $(BUILD)/bench.csv
	@echo "wrote $(REPORT) $(REPORT_JSON)"

clean:
	rm -rf $(BUILD)
