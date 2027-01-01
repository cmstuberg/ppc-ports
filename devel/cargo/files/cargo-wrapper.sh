#!/bin/sh
# cargo for PowerPC Mac OS X (ppc-ports): compiles crates with the
# powerpc-apple-darwin fixes of @LX@/rustc-ppc-fixup (an existing
# RUSTC_WRAPPER, such as sccache, is kept and run by it).
if [ -n "$RUSTC_WRAPPER" ] && [ "$RUSTC_WRAPPER" != @LX@/rustc-ppc-fixup ]; then
    CARGO_PPC_INNER_RUSTC_WRAPPER=$RUSTC_WRAPPER; export CARGO_PPC_INNER_RUSTC_WRAPPER
fi
RUSTC_WRAPPER=@LX@/rustc-ppc-fixup; export RUSTC_WRAPPER

# bindgen (in many -sys crates' build scripts) needs libclang: MacPorts' own from
# clang-22/clang-23 (ppc-ports), unless one is named already.
if [ -z "$LIBCLANG_PATH" ]; then
    for v in 22 23; do
        if [ -f /opt/local/libexec/llvm-$v/lib/libclang.dylib ]; then
            LIBCLANG_PATH=/opt/local/libexec/llvm-$v/lib; export LIBCLANG_PATH; break
        fi
    done
fi

# A MacPorts build (crates vendored in <cargo home>/macports) of a port before
# Mac OS X 10.6: MacPorts' rust PortGroup changes some crates' features there
# (notify: kqueue instead of FSEvents), so the lock file no longer matches, and
# --frozen refuses to fix it. --offline does it from the vendored crates alone,
# as the PortGroup itself does when it patches a dependency.
# C's bool is 4 bytes on PowerPC Mac OS X, Rust's is 1: a C struct with bool
# fields that a crate shares with its own C code (compiled by the cc crate) gets
# two layouts. GCC's -mone-byte-bool makes the C side match Rust. C only (the cc
# crate reads CFLAGS_<target> for C, not C++), kept with the CFLAGS already set
# (cc reads only the first of them it finds), and only if the C compiler takes it.
cc_for_bool=${CC_powerpc_apple_darwin:-${CC:-cc}}
if "$cc_for_bool" -mone-byte-bool -E -x c /dev/null > /dev/null 2>&1; then
    case " ${CFLAGS_powerpc_apple_darwin:-} " in
        *" -mone-byte-bool "*) ;;
        *) CFLAGS_powerpc_apple_darwin="${CFLAGS_powerpc_apple_darwin:-${CFLAGS:-}} -mone-byte-bool"
           export CFLAGS_powerpc_apple_darwin ;;
    esac
fi

# (MacPorts sets HOME to the build's work area; cargo's home defaults to $HOME/.cargo)
ch=${CARGO_HOME:-$HOME/.cargo}

# A build that downloads its crates: fetch them first (with the same lock-file
# options), so that the fixes below see every crate before cargo resolves.
case "$1" in
    build|b|check|c|run|r|test|t|bench|doc|rustc)
        if [ ! -d "$ch/macports" ]; then
            fa=""; want=""
            for a in "$@"; do
                if [ -n "$want" ]; then fa="$fa --manifest-path=$a"; want=""; continue; fi
                case "$a" in
                    --locked|--frozen|--offline) fa="$fa $a" ;;
                    --manifest-path) want=1 ;;
                    --manifest-path=*) fa="$fa $a" ;;
                esac
            done
            @LX@/cargo fetch -q $fa > /dev/null 2>&1
        fi ;;
esac

# Fix crates already on disk (vendored by MacPorts, or extracted from crates.io)
# now, before cargo reads their manifests: some fixes choose different
# dependencies on PowerPC, such as OpenSSL for TLS.
for d in "$ch/macports" "$ch"/registry/src/*; do
    [ -d "$d" ] && @LX@/rustc-ppc-fixup --fix-vendor "$d" > /dev/null 2>&1
done
if [ -d "$ch/macports" ]; then
    n=$#
    while [ $n -gt 0 ]; do
        a=$1; shift; n=$((n - 1))
        if [ "$a" = "--frozen" ]; then a=--offline; fi
        set -- "$@" "$a"
    done
fi
exec @LX@/cargo "$@"
