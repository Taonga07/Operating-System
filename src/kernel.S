.section .text.start
.global _start
_start:
    # Setup stack
    la sp, stack_top

    # Init trap handler
    la t0, trap_handler
    csrw stvec, t0

    # Enable supervisor external interrupts
    li t0, (1 << 9)
    csrs sie, t0

    # Set the entry point for User Mode
    la t0, command_loop
    csrw sepc, t0

    # Configure sstatus to return to U-mode
    # Clear the SPP bit (bit 8) to return to user mode
    csrr t0, sstatus
    li t1, ~(1 << 8)
    and t0, t0, t1

    # Set SPIE (bit 5) so interrupts are enabled when we sret
    li t1, (1 << 5)
    or t0, t0, t1
    csrw sstatus, t0

    # Return to user mode
    sret

.section .text

trap_handler:
    csrr t0, scause

    # Check if interrupt or exception (MSB)
    slli t1, t0, 1          # remove last bit
    blt zero, t0, exception # last bit is sign check if number postive or neagtive

exception:
    li t1, 8                # ecall from U-mode
    bne t0, t1, done        # is not syscall

    ## increment pc to return to next instruction
    csrr t1, sepc
    addi t1, t1, 4
    csrw sepc, t1

    ## check syscall number is valid (hardcode 5 syscalls for now)
    li t1, 6
    bgeu a0, t1, done       # syscall number >= count, invalid

    ## calculate jump offset (each entry is 8 bytes for 64-bit)
    slli t1, a0, 3          # multiply by 8 for 64-bit offset
    la t2, syscall_table
    add t1, t2, t1
    ld t1, 0(t1)            # load function pointer (64-bit)
    jr t1                 # jump to syscall handler

interrupt:
    # Handle interrupts here if needed
    j done

done:
    sret                    # return from supervisor mode

#==============================================================================
# BSS Section - Stack for kernel and initial usermode
#==============================================================================
.section .bss
.align 4

stack_bottom:
    .space 8192         # 8KB stack
stack_top:
