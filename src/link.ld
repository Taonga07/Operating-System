OUTPUT_ARCH(riscv)
OUTPUT_FORMAT("elf64-littleriscv")
ENTRY(_start)

SECTIONS
{
    /* Start at 0x80200000 - kernel load address (OpenSBI is at 0x80000000) */
    . = 0x80200000;

    .text : {
        /* _start MUST be the very first thing */
        KEEP(*(.text.start))
        *(.text)
        *(.text.*)
    }

    . = ALIGN(4K);
    .rodata : {
        *(.rodata)
        *(.rodata.*)
    }

    . = ALIGN(4K);
    .data : {
        *(.data)
        *(.data.*)
    }

    . = ALIGN(4K);
    .bss : {
        __bss_start = .;
        *(.bss)
        *(.bss.*)
        *(COMMON)
        __bss_end = .;
    }

    . = ALIGN(4K);
    _end = .;

    /* Discard unnecessary sections */
    /DISCARD/ : {
        *(.comment)
        *(.eh_frame)
        *(.note*)
    }
}
