.section .text

.global command_loop
command_loop:
    addi sp, sp, -16
    sd ra, 8(sp)
    sd s0, 0(sp)

cmd_loop_start:
    # Print prompt using syscall
    la a1, msg_prompt
    li a0, 3                # syscall 3 = print_string
    ecall

    # Read line using syscall

    li a0, 4                # syscall 4 = read_line
    la a1, input_buffer
    li a2, 64
    ecall

    # If no input, loop again
    beqz a1, cmd_loop_start

    mv s0, a1 # save a1

###############################################
# pharse command
# #############################################

    # Check for "lspci" command
    la a0, cmd_lspci
    call strcmp
    beqz a0, exec_lspci

    # Check for "help" command
    la a0, cmd_help
    call strcmp
    beqz a0, exec_help

    # Check for "poweroff" command
    la a0, cmd_poweroff
    call strcmp
    beqz a0, exec_poweroff

    # Check for "reboot" command
    la a0, cmd_reboot
    call strcmp
    beqz a0, exec_reboot

    # Unknown command
    la a1, msg_unknown
    li a0, 3                # syscall 3 = print_string
    ecall
    # restart loop
    j cmd_loop_start

exec_lspci:
    li a0, 5
    ecall
    j cmd_loop_start

exec_help:
    la a1, msg_help_text
    li a0, 3                # syscall 3 = print_string
    ecall
    j cmd_loop_start

exec_poweroff:
    li a0, 0                # syscall 0 = poweroff
    ecall
    j cmd_loop_start

exec_reboot:
    li a0, 1                # syscall 1 = reboot
    ecall
    j cmd_loop_start

#==============================================================================
# String Comparison
# Input: a0 = string1, a1 = string2
# Output: a0 = 0 if equal, non-zero if different
#==============================================================================
strcmp:
    addi sp, sp, -16
    sd s0, 8(sp)
    sd s1, 0(sp)

    mv s0, a0
    mv s1, a1

strcmp_loop:
    lbu t0, 0(s0)
    lbu t1, 0(s1)

    bne t0, t1, strcmp_diff
    beqz t0, strcmp_equal

    addi s0, s0, 1
    addi s1, s1, 1
    j strcmp_loop

strcmp_equal:
    li a0, 0
    j strcmp_exit

strcmp_diff:
    li a0, 1

strcmp_exit:
    ld s0, 8(sp)
    ld s1, 0(sp)
    addi sp, sp, 16
    ret

#==============================================================================
# Data Section
#==============================================================================
.section .rodata

msg_prompt:
    .asciz "\r>>> "

msg_unknown:
    .asciz "Unknown command. Type 'help' for available commands.\n"

msg_help_text:
    .ascii "\r\nAvailable commands:\r\n"
    .ascii "  lspci    - List PCI devices\r\n"
    .ascii "  help     - Show this help message\r\n"
    .ascii "  poweroff - Power off the system\r\n"
    .asciz "  reboot   - Reboot the system\r\n\r\n"

cmd_lspci:
    .asciz "lspci"

cmd_help:
    .asciz "help"

cmd_poweroff:
    .asciz "poweroff"

cmd_reboot:
    .asciz "reboot"

msg_newline:
    .asciz "\n"

msg_total_devices:
    .asciz "Total devices found: "

#==============================================================================
# BSS Section
#==============================================================================
.section .bss
.align 4

input_buffer:
    .space 64
