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
| `mpstats` | `mpstats submit` fails on 10.5 with "SSL connect error": MacPorts base links Apple's libcurl, which has no TLS 1.2. This version runs it with MacPorts' own curl (only libcurl is redirected), so the weekly statistics job and running it by hand both work. |

Coming next: `llvm-23` and `clang-23` (LLVM 23.1.8 with Darwin PowerPC
restored, see [llvm-darwin-ppc](https://github.com/cmstuberg/llvm-darwin-ppc)),
installed from a prebuilt download by default or built from source with
`+source`, and the ports that depend on them.

## Notes

- Tested on a Power Mac G5 with Mac OS X 10.5.8 and MacPorts 2.12.
- Changes against the upstream Portfiles are marked with comments and kept as
  small as possible, so they are easy to compare and to send upstream.
- Licence: Portfiles follow MacPorts' BSD-style licence, as the ports they are
  based on do.
