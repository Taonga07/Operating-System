.equ SSTATUS_SUM,  0x40000
.equ UART_BASE,    0x10000000

.section .text

#==============================================================================
# Print String to UART
# Input: a1 = string address (User Mode Memory)
# Output: None
#==============================================================================
.globl print_string
print_string:
    addi sp, sp, -16
    sd ra, 8(sp)
    sd s0, 0(sp)

    mv s0, a1                 # Use a1 for string address
    li t0, UART_BASE
    li t6, SSTATUS_SUM        # Pre-load SUM bit mask

print_loop:
    # --- ENTER U-MODE ACCESS ---
    csrs sstatus, t6          # Enable SUM: S-mode can now read U-mode memory
    lbu t1, 0(s0)             # Fetch char from User buffer
    csrc sstatus, t6          # Disable SUM: Protect S-mode from U-mode quirks
    # --- EXIT U-MODE ACCESS ---

    beqz t1, print_done       # Null terminator check

tx_wait:
    lbu t2, 5(t0)             # Check UART Line Status (S-mode Access)
    andi t2, t2, 0x20         # Check THRE (Transmit Holding Register Empty)
    beqz t2, tx_wait

    sb t1, 0(t0)              # Write char to UART (S-mode Access)
    addi s0, s0, 1
    j print_loop

print_done:
    ld ra, 8(sp)
    ld s0, 0(sp)
    addi sp, sp, 16
    ret

    #==============================================================================
    # Read Line from UART
    # Input: a1 = buffer address (User Mode Memory), a2 = max length
    # Output: a0 = number of characters read
    #==============================================================================
    .globl read_line
    read_line:
        addi sp, sp, -32
        sd ra, 24(sp)
        sd s0, 16(sp)
        sd s1, 8(sp)
        sd s2, 0(sp)

        mv s0, a1                 # Buffer address from a1
        mv s1, a2                 # Max length
        li s2, 0                  # Character counter
        li t0, UART_BASE
        li t6, SSTATUS_SUM        # Pre-load SUM bit mask

    read_poll:
        # Ensure SUM is disabled while polling UART Hardware
        csrc sstatus, t6

        lbu t1, 5(t0)             # Check if data is ready (LSR register)
        andi t1, t1, 0x01
        beqz t1, read_poll        # Keep polling if no data

        lbu t1, 0(t0)             # Read char from UART

        # Handle Newline/Return (End of input)
        li t2, 13                 # CR
        beq t1, t2, read_done
        li t2, 10                 # LF
        beq t1, t2, read_done

        # Handle Backspace (0x08 or 0x7F)
        li t2, 127
        beq t1, t2, handle_backspace
        li t2, 8
        beq t1, t2, handle_backspace

        # If buffer full, don't store, just keep polling for Enter/Backspace
        bge s2, s1, read_poll

        # Echo character back to UART
        sb t1, 0(t0)

        # --- ENTER U-MODE ACCESS ---
        csrs sstatus, t6          # Enable SUM
        add t3, s0, s2
        sb t1, 0(t3)              # Write to User memory
        csrc sstatus, t6          # Disable SUM
        # --- EXIT U-MODE ACCESS ---

        addi s2, s2, 1
        j read_poll               # Loop back to poll next char

    handle_backspace:
        beqz s2, read_poll        # Nothing to delete, go back to polling

        # UART Echo Sequence for Backspace: Back, Space, Back
        li t1, 8
        sb t1, 0(t0)
        li t1, ' '
        sb t1, 0(t0)
        li t1, 8
        sb t1, 0(t0)

        addi s2, s2, -1           # Decrement counter
        j read_poll               # Go back to polling

    read_done:
        # Final Echo Newline/CR (S-mode Access)
        li t1, 10
        sb t1, 0(t0)
        li t1, 13
        sb t1, 0(t0)

        # --- ENTER U-MODE ACCESS ---
        # Null terminate the string in User buffer
        csrs sstatus, t6
        add t3, s0, s2
        sb zero, 0(t3)
        csrc sstatus, t6
        # --- EXIT U-MODE ACCESS ---

        mv a0, s2                 # Return character count in a0

        # Restore stack and return
        ld ra, 24(sp)
        ld s0, 16(sp)
        ld s1, 8(sp)
        ld s2, 0(sp)
        addi sp, sp, 32
        ret
