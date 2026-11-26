#!/usr/bin/env python3
"""Backend-agnostic KAT runner.

Loads _build/<backend>_<scheme>.so (built by `make libs`) and replays the KAT
vectors through the common derand ABI (adapters/common_abi.h): kem_* for ML-KEM,
sig_* for ML-DSA and SLH-DSA; selects the library by backend. The FIPS 202
functions (SHA-3, SHAKE) go through the C API of src/include/JKCP.h, in one
library for all of them (<backend>_fips202.so).

Usage:
    python3 kat.py --backend jasmin vectors/*.json
    python3 kat.py --backend mlkem-native --lib-dir _build vectors/mlkem768.json
"""

import argparse
import ctypes
import hashlib
import json
import re
import sys
from ctypes import c_int, c_size_t, c_uint64, c_void_p
from pathlib import Path


def _mldsa(base, vk, sk, sig):
    return {"kind": "mldsa", "base": base,
            "verification_key": vk, "signing_key": sk, "signature": sig}


# SLH-DSA runs on the ML-DSA runner: the same sig_* ABI, the randomness sizes
# (3n for keygen, n for sign) being those of the vectors
def _slhdsa(base, n, sig):
    return _mldsa(base, 2 * n, 4 * n, sig)


def _mlkem(base, pk, sk, ct):
    return {"kind": "mlkem", "base": base,
            "public_key": pk, "secret_key": sk, "ciphertext": ct,
            "shared_secret": 32}


def _fips202(fn, digest=None):
    # fn: the function of JKCP.h, without its jkcp_ prefix; digest: the output
    # length of a hash function (None for an XOF, whose vectors give it)
    return {"kind": "fips202", "base": "fips202", "fn": fn, "digest": digest}


SCHEMES = {
    "ML-DSA-44": _mldsa("mldsa44", 1312, 2560, 2420),
    "ML-DSA-65": _mldsa("mldsa65", 1952, 4032, 3309),
    "ML-DSA-87": _mldsa("mldsa87", 2592, 4896, 4627),
    "ML-KEM-512": _mlkem("mlkem512", 800, 1632, 768),
    "ML-KEM-768": _mlkem("mlkem768", 1184, 2400, 1088),
    "ML-KEM-1024": _mlkem("mlkem1024", 1568, 3168, 1568),
    "SLH-DSA-SHA2-128s": _slhdsa("slhdsasha2128s", 16, 7856),
    "SLH-DSA-SHA2-128f": _slhdsa("slhdsasha2128f", 16, 17088),
    "SLH-DSA-SHA2-192s": _slhdsa("slhdsasha2192s", 24, 16224),
    "SLH-DSA-SHA2-192f": _slhdsa("slhdsasha2192f", 24, 35664),
    "SLH-DSA-SHA2-256s": _slhdsa("slhdsasha2256s", 32, 29792),
    "SLH-DSA-SHA2-256f": _slhdsa("slhdsasha2256f", 32, 49856),
    "SLH-DSA-SHAKE-128s": _slhdsa("slhdsashake128s", 16, 7856),
    "SLH-DSA-SHAKE-128f": _slhdsa("slhdsashake128f", 16, 17088),
    "SLH-DSA-SHAKE-192s": _slhdsa("slhdsashake192s", 24, 16224),
    "SLH-DSA-SHAKE-192f": _slhdsa("slhdsashake192f", 24, 35664),
    "SLH-DSA-SHAKE-256s": _slhdsa("slhdsashake256s", 32, 29792),
    "SLH-DSA-SHAKE-256f": _slhdsa("slhdsashake256f", 32, 49856),
    **{f"SHA3-{n}": _fips202(f"sha3_{n}", n // 8) for n in (224, 256, 384, 512)},
    **{f"SHAKE{n}": _fips202(f"shake{n}") for n in (128, 256)},
}


# The AVX2 backends want 32-byte-aligned buffers. create_string_buffer is only
# malloc-aligned, so over-allocate and expose a 32-aligned from_buffer view: a
# real ctypes object, so it keeps the backing alive and is passed by object
# (ctypes takes its address for the c_void_p params and keeps it alive per call).
_ALIGN = 32


def _aligned(size, data=None):
    store = ctypes.create_string_buffer(size + _ALIGN)
    off = (-ctypes.addressof(store)) % _ALIGN
    view = (ctypes.c_char * size).from_buffer(store, off)
    if data:
        ctypes.memmove(view, bytes(data), len(data))
    return view


def in_buf(data):
    return _aligned(len(data), data)


def out_buf(size):
    return _aligned(size)


def h(block, field):
    return bytes.fromhex(block[field])


class Report:
    def __init__(self):
        self.passed = self.failed = self.skipped = self.unsupported = 0
        self.failures = []

    def check(self, label, ok, detail=""):
        if ok:
            self.passed += 1
        else:
            self.failed += 1
            self.failures.append(f"{label}: {detail}")

    def check_output(self, label, block, field, actual):
        # KAT sources differ in hex case (ML-KEM ACVP is upper, ML-DSA pqc is
        # lower); .hex()/.hexdigest() are lower. Compare case-insensitively.
        if field in block:
            want, got = block[field].lower(), actual.hex()
            self.check(f"{label}.{field}", got == want,
                       f"expected {want[:24]}..., got {got[:24]}...")
        key = field + "_sha3_256"
        if key in block:
            want, got = block[key].lower(), hashlib.sha3_256(actual).hexdigest()
            self.check(f"{label}.{key}", got == want, f"expected {want}, got {got}")


RUNNERS = {}


def runner(kind):
    def register(cls):
        RUNNERS[kind] = cls
        return cls
    return register


class Scheme:
    OPS = ()
    STATE = ()

    def __init__(self, lib, spec):
        self.spec = spec
        self.cid = None
        self.bind(lib)

    def bind(self, lib):
        raise NotImplementedError

    def reset(self):
        for name in self.STATE:
            setattr(self, name, None)

    def run(self, tests, rep):
        for t in tests:
            self.cid = t.get("count", "?")
            self.reset()
            for op in self.OPS:
                # a list of blocks runs the operation once per block, in order
                blocks = t.get(op, [])
                for b in blocks if isinstance(blocks, list) else [blocks]:
                    getattr(self, op)(b, rep)

    def label(self, op):
        return f"[{self.cid}] {op}"


@runner("mldsa")
class MLDSA(Scheme):
    OPS = ("keygen", "sign", "verify")
    STATE = ("vk", "sk", "sig", "ctx", "msg")

    def bind(self, lib):
        self.keygen_fn = lib.sig_keygen
        self.keygen_fn.restype, self.keygen_fn.argtypes = None, [c_void_p] * 3
        self.sign_fn = lib.sig_sign
        self.sign_fn.restype = c_int
        self.sign_fn.argtypes = [c_void_p, c_void_p, c_void_p, c_size_t,
                                 c_void_p, c_size_t, c_void_p]
        self.verify_fn = lib.sig_verify
        self.verify_fn.restype = c_int
        self.verify_fn.argtypes = [c_void_p, c_void_p, c_size_t, c_void_p,
                                   c_size_t, c_void_p]

    def keygen(self, b, rep):
        vkb, skb = out_buf(self.spec["verification_key"]), out_buf(self.spec["signing_key"])
        self.keygen_fn(vkb, skb, in_buf(h(b, "seed")))
        self.vk, self.sk = vkb.raw, skb.raw
        rep.check_output(self.label("keygen"), b, "verification_key", self.vk)
        rep.check_output(self.label("keygen"), b, "signing_key", self.sk)

    def sign(self, b, rep):
        sk = h(b, "signing_key") if "signing_key" in b else self.sk
        self.ctx, self.msg = h(b, "context"), h(b, "message")
        sigb = out_buf(self.spec["signature"])
        r = self.sign_fn(sigb, in_buf(sk),
                         in_buf(self.ctx), len(self.ctx),
                         in_buf(self.msg), len(self.msg),
                         in_buf(h(b, "randomness")))
        rep.check(self.label("sign") + ".result", r == b.get("result", 0), f"got {r}")
        self.sig = sigb.raw
        rep.check_output(self.label("sign"), b, "signature", self.sig)

    def verify(self, b, rep):
        vk = h(b, "verification_key") if "verification_key" in b else self.vk
        ctx = h(b, "context") if "context" in b else self.ctx
        msg = h(b, "message") if "message" in b else self.msg
        sig = h(b, "signature") if "signature" in b else self.sig
        r = self.verify_fn(in_buf(vk),
                           in_buf(ctx), len(ctx),
                           in_buf(msg), len(msg),
                           in_buf(sig))
        # verify only promises 0 or nonzero: compare acceptance, not the value
        rep.check(self.label("verify") + ".result",
                  (r == 0) == (b.get("result", 0) == 0), f"got {r}")


@runner("mlkem")
class MLKEM(Scheme):
    OPS = ("keygen", "encaps", "decaps", "check_pk", "check_sk")
    STATE = ("pk", "sk", "ct", "ss")

    def bind(self, lib):
        self.keypair_fn = lib.kem_keypair_derand
        self.keypair_fn.restype, self.keypair_fn.argtypes = c_int, [c_void_p] * 3
        self.enc_fn = lib.kem_enc_derand
        self.enc_fn.restype, self.enc_fn.argtypes = c_int, [c_void_p] * 4
        self.dec_fn = lib.kem_dec
        self.dec_fn.restype, self.dec_fn.argtypes = c_int, [c_void_p] * 3
        # The key checks are optional in the ABI: None for a backend that
        # does not perform them.
        self.check_fn = {}
        for op in ("check_pk", "check_sk"):
            f = getattr(lib, f"kem_{op}", None)
            if f is not None:
                f.restype, f.argtypes = c_int, [c_void_p]
            self.check_fn[op] = f

    def keygen(self, b, rep):
        pkb, skb = out_buf(self.spec["public_key"]), out_buf(self.spec["secret_key"])
        r = self.keypair_fn(pkb, skb, in_buf(h(b, "coins")))
        rep.check(self.label("keygen") + ".result", r == b.get("result", 0), f"got {r}")
        self.pk, self.sk = pkb.raw, skb.raw
        rep.check_output(self.label("keygen"), b, "public_key", self.pk)
        rep.check_output(self.label("keygen"), b, "secret_key", self.sk)

    def encaps(self, b, rep):
        pk = h(b, "public_key") if "public_key" in b else self.pk
        ctb, ssb = out_buf(self.spec["ciphertext"]), out_buf(self.spec["shared_secret"])
        r = self.enc_fn(ctb, ssb, in_buf(pk), in_buf(h(b, "coins")))
        rep.check(self.label("encaps") + ".result", r == b.get("result", 0), f"got {r}")
        self.ct, self.ss = ctb.raw, ssb.raw
        rep.check_output(self.label("encaps"), b, "ciphertext", self.ct)
        rep.check_output(self.label("encaps"), b, "shared_secret", self.ss)

    def decaps(self, b, rep):
        ct = h(b, "ciphertext") if "ciphertext" in b else self.ct
        sk = h(b, "secret_key") if "secret_key" in b else self.sk
        ssb = out_buf(self.spec["shared_secret"])
        r = self.dec_fn(ssb, in_buf(ct), in_buf(sk))
        rep.check(self.label("decaps") + ".result", r == b.get("result", 0), f"got {r}")
        rep.check_output(self.label("decaps"), b, "shared_secret", ssb.raw)

    # A key check runs the exported check, and on a rejected key also enc
    # (zero coins) or dec (zero ciphertext), which must reject it the same way.
    def check_pk(self, b, rep):
        if self.check_fn["check_pk"] is None:
            rep.unsupported += 1
            return
        pk, want = in_buf(h(b, "public_key")), b.get("result", 0)
        r = self.check_fn["check_pk"](pk)
        rep.check(self.label("check_pk") + ".result", r == want, f"got {r}")
        if want != 0:
            ctb, ssb = out_buf(self.spec["ciphertext"]), out_buf(self.spec["shared_secret"])
            r = self.enc_fn(ctb, ssb, pk, in_buf(bytes(32)))
            rep.check(self.label("check_pk") + ".encaps", r == want, f"got {r}")

    def check_sk(self, b, rep):
        if self.check_fn["check_sk"] is None:
            rep.unsupported += 1
            return
        sk, want = in_buf(h(b, "secret_key")), b.get("result", 0)
        r = self.check_fn["check_sk"](sk)
        rep.check(self.label("check_sk") + ".result", r == want, f"got {r}")
        if want != 0:
            ssb = out_buf(self.spec["shared_secret"])
            r = self.dec_fn(ssb, in_buf(bytes(self.spec["ciphertext"])), sk)
            rep.check(self.label("check_sk") + ".decaps", r == want, f"got {r}")


def jkcp_size(name):
    """the value of the macro JKCP_<name>_SIZE of src/include/JKCP.h"""
    header = Path(__file__).resolve().parent.parent / "src" / "include" / "JKCP.h"
    return int(re.search(rf"^#define JKCP_{name}_SIZE (\d+)$", header.read_text(), re.M).group(1))


@runner("fips202")
class FIPS202(Scheme):
    """Each test runs three times: through the one-shot function; through
    the incremental API, with the message absorbed in three parts and the
    output squeezed in two, after and between zero-length squeezes; through
    the 4-way API, absorbed the same way (broadcast absorb, then the
    four-buffer absorb, then broadcast again) and squeezed the same way.
    Each output must be the digest. In the 4-way run, lane 0 has the message;
    the other lanes have other bytes in its middle part, and their outputs
    must be those of hashlib."""
    OPS = ("hash",)

    def bind(self, lib):
        fn = "jkcp_" + self.spec["fn"]

        def f(name, argtypes):
            g = getattr(lib, name)
            g.restype, g.argtypes = None, argtypes
            return g
        p, n = c_void_p, c_uint64
        self.oneshot = f(fn, [p, p, n] if self.spec["digest"] else [p, n, p, n])
        self.init = f(fn + "_init", [p])
        self.absorb = f("jkcp_keccak_absorb", [p, p, n])
        self.squeeze = f("jkcp_keccak_squeeze", [p, p, n])
        self.init4 = f(fn + "x4_init", [p])
        self.absorb4_bcast = f("jkcp_keccakx4_absorb_bcast", [p, p, n])
        self.absorb4 = f("jkcp_keccakx4_absorb", [p, p, p, p, p, n])
        self.squeeze4 = f("jkcp_keccakx4_squeeze", [p, p, p, p, p, n])
        self.state, self.state4 = jkcp_size("STATE"), jkcp_size("X4_STATE")

    def reference(self, msg, n):
        f = getattr(hashlib, self.spec["fn"].replace("shake", "shake_"))
        return f(msg).digest() if self.spec["digest"] else f(msg).digest(n)

    def hash(self, b, rep):
        msg = h(b, "message")
        n = self.spec["digest"] or b["output_length"]
        label = self.label("hash")

        out = out_buf(n)
        if self.spec["digest"]:
            self.oneshot(out, in_buf(msg), len(msg))
        else:
            self.oneshot(out, n, in_buf(msg), len(msg))
        rep.check_output(label + ".oneshot", b, "digest", out.raw)

        cuts = [0, len(msg) // 3, 2 * len(msg) // 3, len(msg)]
        parts = [msg[a:c] for a, c in zip(cuts, cuts[1:])]
        k = n // 2

        st = out_buf(self.state)
        self.init(st)
        for part in parts:
            self.absorb(st, in_buf(part), len(part))
        o1, o2 = out_buf(k), out_buf(n - k)
        self.squeeze(st, out_buf(0), 0)
        self.squeeze(st, o1, k)
        self.squeeze(st, out_buf(0), 0)
        self.squeeze(st, o2, n - k)
        rep.check_output(label + ".incremental", b, "digest", o1.raw + o2.raw)

        mids = [bytes(x ^ lane for x in parts[1]) for lane in range(4)]
        st4 = out_buf(self.state4)
        self.init4(st4)
        self.absorb4_bcast(st4, in_buf(parts[0]), len(parts[0]))
        self.absorb4(st4, *map(in_buf, mids), len(parts[1]))
        self.absorb4_bcast(st4, in_buf(parts[2]), len(parts[2]))
        o1, o2 = [out_buf(k) for _ in range(4)], [out_buf(n - k) for _ in range(4)]
        self.squeeze4(st4, *(out_buf(0) for _ in range(4)), 0)
        self.squeeze4(st4, *o1, k)
        self.squeeze4(st4, *(out_buf(0) for _ in range(4)), 0)
        self.squeeze4(st4, *o2, n - k)
        rep.check_output(f"{label}.x4[0]", b, "digest", o1[0].raw + o2[0].raw)
        for lane in range(1, 4):
            want = self.reference(parts[0] + mids[lane] + parts[2], n)
            got = o1[lane].raw + o2[lane].raw
            rep.check(f"{label}.x4[{lane}]", got == want,
                      f"expected {want.hex()[:24]}..., got {got.hex()[:24]}...")


def load_backend(backend, scheme_base, lib_dir):
    lib_path = lib_dir / f"{backend}_{scheme_base}.so"
    if not lib_path.exists():
        # A backend need not provide every parameter set (e.g. jasmin has only
        # mldsa65 / mlkem768 / mlkem1024). Signal "unsupported" so the caller
        # can skip rather than abort the whole run.
        return None
    try:
        return ctypes.CDLL(str(lib_path))
    except OSError as e:
        raise SystemExit(f"cannot load {lib_path}: {e}\n"
                         "(backends are x86-64 + AVX2; load them on a matching host)")


def run_file(path, backend, lib_dir, rep):
    data = json.loads(path.read_text())
    algo = data["algorithm"]
    if algo not in SCHEMES:
        raise SystemExit(f"{path}: unknown algorithm {algo!r}")
    spec = SCHEMES[algo]
    lib = load_backend(backend, spec["base"], lib_dir)
    if lib is None:
        print(f"{path.name}: {backend} / {algo}, skipped (no {backend}_{spec['base']}.so)")
        rep.skipped += 1
        return
    tests = data.get("tests", [])
    print(f"{path.name}: {backend} / {algo}, {len(tests)} test(s)")
    RUNNERS[spec["kind"]](lib, spec).run(tests, rep)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("vectors", nargs="+", type=Path, help="KAT JSON file(s)")
    ap.add_argument("--backend", required=True, help="backend name, e.g. jasmin, mlkem-native")
    ap.add_argument("--lib-dir", type=Path,
                    default=Path(__file__).resolve().parent / "_build")
    args = ap.parse_args(argv)

    rep = Report()
    for path in args.vectors:
        run_file(path, args.backend, args.lib_dir, rep)

    print(f"\n{rep.passed} passed, {rep.failed} failed, {rep.skipped} file(s) skipped"
          + (f", {rep.unsupported} key check(s) not supported by {args.backend}"
             if rep.unsupported else ""))
    for f in rep.failures:
        print(f"  FAIL {f}")
    return 1 if rep.failed else 0


if __name__ == "__main__":
    sys.exit(main())
