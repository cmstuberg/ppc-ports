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
# (MacPorts sets HOME to the build's work area; cargo's home defaults to $HOME/.cargo)
ch=${CARGO_HOME:-$HOME/.cargo}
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
