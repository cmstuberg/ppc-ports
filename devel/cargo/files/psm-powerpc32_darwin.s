#include "psm.h"
/* 32-bit PowerPC, Mach-O (Mac OS X 10.5). Same code as powerpc32.s; Darwin's
   ABI also passes arguments in r3-r6 and keeps the back chain at 0(r1).
   Written for Mac OS X 10.5's own assembler too (which GCC uses): register
   names with the r prefix (numbers for LLVM's, below), and no .cfi directives,
   which it lacks. No unwind
   crosses these frames: stacker catches a panic on the new stack and resumes
   it once back on the old one. */

#if defined(__clang__)
/* LLVM's assembler takes bare register numbers only */
#define r0 0
#define r1 1
#define r3 3
#define r4 4
#define r5 5
#define r6 6
#endif

.text
.globl _rust_psm_stack_direction
.p2align 2
_rust_psm_stack_direction:
/* extern "C" fn() -> u8 */
    li r3, STACK_DIRECTION_DESCENDING
    blr


.globl _rust_psm_stack_pointer
.p2align 2
_rust_psm_stack_pointer:
/* extern "C" fn() -> *mut u8 */
    mr r3, r1
    blr


.globl _rust_psm_replace_stack
.p2align 2
_rust_psm_replace_stack:
/* extern "C" fn(r3: usize, r4: extern "C" fn(usize), r5: *mut u8) */
    addi r5, r5, -16
    mr r1, r5
    mtctr r4
    bctr


.globl _rust_psm_on_stack
.p2align 2
_rust_psm_on_stack:
/* extern "C" fn(r3: usize, r4: usize, r5: extern "C" fn(usize, usize), r6: *mut u8) */
    mflr r0
    stw r0, -24(r6)
    sub r6, r6, r1
    addi r6, r6, -32
    stwux r1, r1, r6
    mtctr r5
    bctrl
    lwz r0, 8(r1)
    mtlr r0
    lwz r1, 0(r1)
    blr
