.section .data

# Register Offsets
.equ PCI_VENDOR_ID,  0x0
.equ PCI_DEVICE_ID,  0x2
.equ PCI_CLASS_CODE, 0xB
.equ PCI_SUBCLASS,   0xA
.equ PCI_PROG_IF,    0x9
.equ PCI_REVISION,   0x8
.equ PCI_HDR_TYPE,   0xE
.equ PCI_BAR0,       0x10
.equ PCI_BAR1,       0x14
.equ PCI_BAR4,       0x20

# --- ECAM Constants ---
.equ PCIE_ECAM_BASE, 0x30000000
.equ ECAM_SIZE,      0x10000000

# String constants with \r\n for terminal alignment
msg_found:          .asciz "\r\n[PCI DEVICE FOUND]\r\n"
msg_vendor_label:   .asciz "  Vendor ID:  0x"
msg_device_label:   .asciz "  Device ID:  0x"
msg_class_label:    .asciz "  Class:      0x"
msg_subclass_label: .asciz "  Subclass:   0x"
msg_progif_label:   .asciz "  Prog IF:    0x"
msg_revision_label: .asciz "  Revision:   0x"
msg_header_label:   .asciz "  Header:     0x"
msg_bar0_label:     .asciz "  BAR0:       0x"
msg_bar4_label:     .asciz "  BAR4:       0x"
msg_bus_dev_func:   .asciz "  Location:   Bus "
msg_dev_func:       .asciz ", Device "
msg_func:           .asciz ", Function "
msg_class_desc:     .asciz "  Type:       "
msg_display_ctrl:   .asciz "Display Controller"
msg_network_ctrl:   .asciz "Network Controller"
msg_storage_ctrl:   .asciz "Storage Controller"
msg_bridge:         .asciz "Bridge Device"
msg_unknown_dev:    .asciz "Unknown Device"
msg_newline:        .asciz "\r\n"
msg_total_devices:  .asciz "Total devices found: "

.section .text

.globl pci_scan
pci_scan:
    addi sp, sp, -32
    sd ra, 24(sp)
    sd s0, 16(sp)
    sd s1, 8(sp)
    sd s2, 0(sp)

    li s0, PCIE_ECAM_BASE
    li t1, ECAM_SIZE
    add s1, s0, t1
    li s2, 0

pci_loop:
    lhu t0, PCI_VENDOR_ID(s0)
    li t1, 0xFFFF
    beq t0, t1, next_function

    addi s2, s2, 1

    la a1, msg_found
    call print_string

    call print_bus_dev_func

    la a1, msg_vendor_label
    call print_string
    lhu a0, PCI_VENDOR_ID(s0)
    call print_hex_halfword
    la a1, msg_newline
    call print_string

    la a1, msg_device_label
    call print_string
    lhu a0, PCI_DEVICE_ID(s0)
    call print_hex_halfword
    la a1, msg_newline
    call print_string

    la a1, msg_class_label
    call print_string
    lbu a0, PCI_CLASS_CODE(s0)
    call print_hex_byte
    la a1, msg_newline
    call print_string

    la a1, msg_subclass_label
    call print_string
    lbu a0, PCI_SUBCLASS(s0)
    call print_hex_byte
    la a1, msg_newline
    call print_string

    call print_device_type

    lwu t3, PCI_BAR0(s0)
    beqz t3, skip_bar0
    la a1, msg_bar0_label
    call print_string
    lwu a0, PCI_BAR0(s0)
    call print_hex_word
    la a1, msg_newline
    call print_string

skip_bar0:
    lwu t3, PCI_BAR4(s0)
    beqz t3, next_function
    la a1, msg_bar4_label
    call print_string
    lwu a0, PCI_BAR4(s0)
    call print_hex_word
    la a1, msg_newline
    call print_string

next_function:
    li t3, 0x1000
    add s0, s0, t3
    bltu s0, s1, pci_loop

    la a1, msg_newline
    call print_string
    la a1, msg_total_devices
    call print_string
    mv a0, s2
    call print_decimal
    la a1, msg_newline
    call print_string

    ld s2, 0(sp)
    ld s1, 8(sp)
    ld s0, 16(sp)
    ld ra, 24(sp)
    addi sp, sp, 32
    ret

# --- Helper Functions ---

.globl print_bus_dev_func
print_bus_dev_func:
    addi sp, sp, -32
    sd ra, 24(sp)
    sd s3, 16(sp)
    sd s4, 8(sp)
    sd s5, 0(sp)

    li t0, PCIE_ECAM_BASE
    sub t1, s0, t0
    srli t2, t1, 20
    andi t2, t2, 0xFF
    mv s3, t2
    srli t3, t1, 15
    andi t3, t3, 0x1F
    mv s4, t3
    srli t4, t1, 12
    andi t4, t4, 0x7
    mv s5, t4

    la a1, msg_bus_dev_func
    call print_string
    mv a0, s3
    call print_decimal
    la a1, msg_dev_func
    call print_string
    mv a0, s4
    call print_decimal
    la a1, msg_func
    call print_string
    mv a0, s5
    call print_decimal
    la a1, msg_newline
    call print_string

    ld s5, 0(sp)
    ld s4, 8(sp)
    ld s3, 16(sp)
    ld ra, 24(sp)
    addi sp, sp, 32
    ret

.globl print_device_type
print_device_type:
    addi sp, sp, -16
    sd ra, 8(sp)
    la a1, msg_class_desc
    call print_string
    lbu t0, PCI_CLASS_CODE(s0)
    li t1, 0x03
    beq t0, t1, type_display
    li t1, 0x02
    beq t0, t1, type_network
    li t1, 0x01
    beq t0, t1, type_storage
    li t1, 0x06
    beq t0, t1, type_bridge
    la a1, msg_unknown_dev
    j type_print
type_display: la a1, msg_display_ctrl
    j type_print
type_network: la a1, msg_network_ctrl
    j type_print
type_storage: la a1, msg_storage_ctrl
    j type_print
type_bridge:  la a1, msg_bridge
type_print:
    call print_string
    la a1, msg_newline
    call print_string
    ld ra, 8(sp)
    addi sp, sp, 16
    ret

.globl print_hex_byte
print_hex_byte:
    addi sp, sp, -16
    sd ra, 8(sp)
    andi a0, a0, 0xFF
    li t0, 2
    call print_hex_generic
    ld ra, 8(sp)
    addi sp, sp, 16
    ret

.globl print_hex_halfword
print_hex_halfword:
    addi sp, sp, -16
    sd ra, 8(sp)
    li t1, 0xFFFF
    and a0, a0, t1
    li t0, 4
    call print_hex_generic
    ld ra, 8(sp)
    addi sp, sp, 16
    ret

.globl print_hex_word
print_hex_word:
    addi sp, sp, -16
    sd ra, 8(sp)
    li t0, 8
    call print_hex_generic
    ld ra, 8(sp)
    addi sp, sp, 16
    ret

print_hex_generic:
    addi sp, sp, -48
    sd ra, 40(sp)
    sd s0, 32(sp)
    sd s1, 24(sp)
    mv s0, a0
    mv s1, t0
hex_loop:
    beqz s1, hex_done
    addi s1, s1, -1
    slli t1, s1, 2
    srl t2, s0, t1
    andi t2, t2, 0xF
    li t3, 10
    blt t2, t3, hex_digit
    addi t2, t2, 87
    j hex_print
hex_digit: addi t2, t2, 48
hex_print:
    la t4, hex_temp_buf
    sb t2, 0(t4)
    sb zero, 1(t4)
    mv a1, t4               # Use a1 for print_string
    call print_string
    j hex_loop
hex_done:
    ld s1, 24(sp)
    ld s0, 32(sp)
    ld ra, 40(sp)
    addi sp, sp, 48
    ret

.globl print_decimal
print_decimal:
    addi sp, sp, -32
    sd ra, 24(sp)
    sd s0, 16(sp)
    sd s1, 8(sp)
    mv s0, a0
    la s1, dec_temp_buf
    addi s1, s1, 19
    sb zero, 0(s1)
    li t0, 10
dec_loop:
    remu t1, s0, t0
    divu s0, s0, t0
    addi t1, t1, 48
    addi s1, s1, -1
    sb t1, 0(s1)
    bnez s0, dec_loop
    mv a1, s1               # Use a1 for print_string
    call print_string
    ld s1, 8(sp)
    ld s0, 16(sp)
    ld ra, 24(sp)
    addi sp, sp, 32
    ret

.section .bss
hex_temp_buf: .space 2
dec_temp_buf: .space 20
