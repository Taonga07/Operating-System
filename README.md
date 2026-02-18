x/16xw 0x30000000

.equ SSTATUS_SUM,  0x40000

info reg

riscv64-unknown-elf-gdb build/kernel.elf -ex "target remote localhost:1234"

on boot get init file size allocate memory in ram then point to it

telnet localhost 4444
