.section .rodata
.align 3

.global SYSCALL_COUNT
.equ SYSCALL_COUNT, (syscall_table_end - syscall_table) / 8
.global syscall_table
syscall_table:
    .dword sys_poweroff     # Index 0
    .dword sys_reboot       # Index 1
    .dword sys_panic        # Index 2
    .dword sys_print_string # Index 3
    .dword sys_read_line    # Index 4
    .dword sys_pci_scan     # indes 5

syscall_table_end:

.section .text

#==============================================================================
# Syscall Handlers (Called from kernel mode via trap handler)
#==============================================================================
sys_poweroff:
    li t0, 0x100000     # Syscon poweroff addr
    li t1, 0x5555       # Load magic number
    sw t1, 0(t0)

sys_reboot:
    li t0, 0x100000     # Syscon reboot addr
    li t1, 0x7777       # Load magic number
    sw t1, 0(t0)

sys_panic:                  # a0 = pointer to error message
    call sys_poweroff

sys_print_string:           # a0 = string address
    call print_string
    sret

sys_read_line:              # a0 = buffer address, a1 = max length
    call read_line
    sret

sys_pci_scan:
    call pci_scan
    sret
