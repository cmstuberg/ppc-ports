# ppc-ports

A [MacPorts](https://www.macports.org/) ports overlay for **Mac OS X 10.5 Leopard
on PowerPC** (G4 and G5). It adds ports that MacPorts doesn't offer for PowerPC
and fixes ports that don't build or work there.

## Setup (once)

You need MacPorts' git (10.5 has none, and the clone needs modern TLS):

    sudo port install git

Then:

    sudo git clone https://github.com/cmstuberg/ppc-ports.git /opt/local/var/macports/sources/ppc-ports

Then edit `/opt/local/etc/macports/sources.conf` and add this line **above** the
`rsync://rsync.macports.org/...` line, so these ports take precedence:

    file:///opt/local/var/macports/sources/ppc-ports

Then run

    sudo port sync

which indexes the overlay. From then on every `sudo port sync` (or
`selfupdate`) also updates it with `git pull` and re-indexes it, and
`sudo port install <name>` uses these ports where they exist.

## Ports

| Port | What's different |
|---|---|
| `llvm-23`, `clang-23` | LLVM/clang 23.1.8 with Darwin PowerPC restored ([llvm-darwin-ppc](https://github.com/cmstuberg/llvm-darwin-ppc)): all targets, the LLVM tools, clang-tools-extra (clangd, clang-tidy, clang-format, ...) and lld, as MacPorts' own ports have. Installs a prebuilt, checksummed tree from a GitHub release (about 200 MB, shared by both ports). `clang-mp-23` uses MacPorts GCC 15's libstdc++ and follows MacPorts' conventions (`-stdlib=macports-libstdc++`, libatomic). |
| `llvm-22`, `clang-22` | The same for LLVM 22.1.8 (more ports accept `llvm-22`). Built without LLVM assertions, as MacPorts' own LLVM ports are; `+assertions` installs the earlier build with them (slower; catches internal errors). The two are binary compatible (ABI-breaking checks on in both), so the variant may differ between llvm, clang and mlir. The same goes for the 23 ports. |
| `mlir-23`, `mlir-22` | MLIR (libraries, `mlir-opt`, `mlir-translate`, `mlir-tblgen`, CMake package) from its own prebuilt release, on top of `llvm-NN`. Tested by lowering MLIR to PowerPC code with clang and running it. |
| `flang-23` | Flang 23.1.8, LLVM's Fortran compiler (`flang-mp-23`), with the Fortran runtime and intrinsic modules, from its own prebuilt release on top of `llvm-23`, `clang-23` and `mlir-23`. Upstream flang refuses 32-bit hosts; this one runs on the G4/G5. Tested with modules, allocatable arrays, sections, assumed-shape arguments, formatted I/O and IEEE arithmetic at -O0 and -O2. |
| `rust`, `cargo`, `rust-src` | Rust 1.100.1 (build 7) for PowerPC Mac OS X ([rust-darwin-ppc](https://github.com/cmstuberg/rust-darwin-ppc)): the `powerpc-apple-darwin` target, with `rustc`, `rustdoc` and `cargo` running on the G4/G5 itself. Prebuilt, in the layout of MacPorts' own `rust`/`cargo` (one download for both). rustc uses `libLLVM` from `llvm-22`; cargo uses MacPorts curl and OpenSSL 3. Some common crates (`libc`, `psm`, ...) do not know this target yet, so `cargo` (a small wrapper) runs rustc through `rustc-ppc-fixup`, which adds the fixes to those crates in place before they are compiled; lock files are left alone, so `--frozen` and vendored MacPorts builds work. `rust-src` adds the standard library's source, for ports that rebuild it (`-Zbuild-std`). Tested on a G5: native compiles, C calls with structs by value both ways, and `cargo install ripgrep` (16.0.0) builds a working `rg`. Rust programs unwind with MacPorts' `libunwind`; frameworks that 10.5 still keeps inside an umbrella (CoreGraphics in ApplicationServices, ...) link through it; `cargo run` works (Leopard refuses exec in a threaded process, so cargo runs the program as a child). 64-bit atomics (`AtomicU64`) come from GCC's libatomic (a lock: correct within a program, not lock-free). In MacPorts builds, `cargo` also fixes the vendored crates before resolving (TLS through OpenSSL via native-tls), lets 10.5 builds update their lock file offline (MacPorts' rust PortGroup changes some crates' features there), points bindgen at clang-22's libclang, and compiles crates' C code with `-mone-byte-bool`: C's `bool` is 4 bytes on PowerPC Mac OS X, Rust's 1, so structs shared between a crate's Rust and C code need the C side to match. Fixes to crates' manifests (such as TLS through OpenSSL) reach MacPorts' vendored builds, not builds that download crates (cargo resolves those from the registry index). |
| `libclc-23` | OpenCL's built-in library for AMDGPU, NVPTX and SPIR-V (the stock subport needs macOS 10.12 and libc++). Built on the Mac from the LLVM 23.1.8 source with `clang-23`; takes a while on a G5. |
| `hwloc` | On PowerPC Macs (no `machdep.cpu` sysctls) the topology had no cores, so Open MPI could not place processes. Cores per package now come from `hw.physicalcpu` / `hw.packages`. |
| `spirv-tools` | abseil's thread id uses `pthread_threadid_np` (10.6+); 10.5 uses the Mach thread port. Links GCC's libatomic for 64-bit atomics on 32-bit PowerPC. Decodes strings correctly when a module's byte order differs from the host's (upstream read them from the unconverted words, so `spirv-val`/`spirv-dis` on a big-endian Mac rejected ordinary little-endian SPIR-V). |
| `spirv-llvm-translator-22`, `spirv-llvm-translator-23` | LLVM IR to and from SPIR-V (`llvm-spirv-mp-23`), built against `llvm-23` with `clang-23` (the stock subport needs macOS 10.12 and libc++). Writes and reads SPIR-V little-endian on a big-endian host too, as every other producer does, and decodes 64/16/8-bit literals arithmetically. Tested on a G5: OpenCL C -> clang-23 -> llvm-spirv -> `spirv-val` and back, 64-bit constants exact. |
| `py-llvmlite` | Links the shared `libLLVM` on PowerPC (all of LLVM linked statically exceeds the 16 MB reach of a PowerPC branch). Compiling IR to PowerPC code works; the JIT does not yet (LLVM's RuntimeDyld has no PowerPC Mach-O support), so Numba won't run yet. |
| `c3` | Builds with `clang-22` (GCC puts `main` in `__text_startup`, which ld64-97 can't branch out of in a binary this large), with legacy-support and without `-Werror`. The compiler runs and cross-compiles; C3 has no PowerPC Mac target yet. |
| `clspv` | OpenCL C to Vulkan SPIR-V. Links `libLLVM` once (not also LLVM's static libraries: that put LLVM in the process twice), packs SPIR-V strings correctly on big-endian hosts, and builds clang's headers with `-UPPC` (GCC predefines `PPC`). Output is valid SPIR-V (checked with `spirv-val`), written in the host's byte order (big-endian here; SPIR-V readers accept either). |
| `include-what-you-use` | 0.27 with C++17 from GCC 15 and no Python 3.14 step; builds against `clang-23`. |
| `openmpi` (`openmpi-gcc15`, `openmpi-clang22`, `openmpi-clang23`) | Open MPI 5 on 32-bit PowerPC: configure no longer refuses a 4-byte pointer, the bundled PMIx/PRRTE headers keep the system `intptr_t`, and GCC's libatomic provides 64-bit atomics. Two runtime fixes: PMIx copied boolean attributes as one byte (a 4-byte big-endian `true` read as false, so `mpirun` never printed the ranks' output), and PRRTE/PMIx leave out libevent's kqueue backend on 10.5 (it misses pipe events; the launcher hung). Needs `hwloc` from this overlay. Tested on a G5: `mpirun -n 4` with stdout and stderr from every rank. |
| `mpich` | The `-clang22`/`-clang23` subports are allowed on 10.5 (our clangs run there). `mpich-clang23` is tested with a 4-process MPI program. |
| `mpstats` | `mpstats submit` fails on 10.5 with "SSL connect error": MacPorts base links Apple's libcurl, which has no TLS 1.2. This version runs it with MacPorts' own curl (only libcurl is redirected), so the weekly statistics job and running it by hand both work. |
| `py-maturin` | MacPorts' port, allowed on PowerPC: there maturin is built without its upload feature (its TLS needs Security framework APIs from 10.6 and later), which building wheels does not use, and knows Mac OS X on PowerPC as a target (wheels tagged `macosx_10_5_ppc`). Python packages written in Rust build with it: tested with `py313-pydantic_core` (MacPorts' port, unchanged) and `py313-orjson`. |
| `py-orjson` | MacPorts' port, allowed on PowerPC. |
| `pngquant` | MacPorts' port; on PowerPC it reads images with libpng (the Cocoa reader sends selectors 10.5 lacks). Tested on a G5. |
| `vx` | The Vx language (MLIR-based compiler, `vxc`, `vx-analyzer`), MacPorts' port with a patch for Mac OS X 10.5 PowerPC: no Metal, CoreML or Neural Engine there, so the portable CPU backend; `malloc` for its 16-byte buffers (no `aligned_alloc` before 10.15); a lock where there are no 64-bit atomics; MLIR passes registered once (a second registration aborts in LLVM built with assertions); the backend library named by `@rpath`; the 10.5 SDK when `xcrun --show-sdk-path` is missing. Tested on a G5: installs, compiles and runs its test programs with the expected output. |

Ports elsewhere in MacPorts that depend on `clang-23` work with these as they are; for example `ccls-clang-23` builds unchanged and works as a language server.

These ports fetch their downloads with MacPorts' `curl`: MacPorts base on 10.5 uses Apple's libcurl, which cannot reach GitHub over modern TLS.

Coming next: Open MPI 5 (computes correctly on 32-bit PowerPC; output forwarding still being fixed), `flang` and `lldb`.

## Notes

- Tested on a Power Mac G5 with Mac OS X 10.5.8 and MacPorts 2.12.
- Changes against the upstream Portfiles are marked with comments and kept as
  small as possible, so they are easy to compare and to send upstream.
- Licence: Portfiles follow MacPorts' BSD-style licence, as the ports they are
  based on do.
