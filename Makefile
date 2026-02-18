# Toolchain
CROSS_COMPILE = riscv64-unknown-elf-
AS = $(CROSS_COMPILE)as
LD = $(CROSS_COMPILE)ld
OBJCOPY = $(CROSS_COMPILE)objcopy
OBJDUMP = $(CROSS_COMPILE)objdump

# Directories
SRC_DIR = src
BUILD_DIR = build
DTB_DIR = dtb

# --- AUTOMATIC FILE DISCOVERY ---
SRCS_AUTO = $(wildcard $(SRC_DIR)/*.S)

# Filter out kernel.S and syscalls.S, then prepend them in the correct order
SRCS_REST = $(filter-out $(SRC_DIR)/kernel.S $(SRC_DIR)/syscalls.S, $(SRCS_AUTO))
SRCS = $(SRC_DIR)/kernel.S $(SRC_DIR)/syscalls.S $(SRCS_REST)

OBJS = $(patsubst $(SRC_DIR)/%.S, $(BUILD_DIR)/%.o, $(SRCS))

ELF = $(BUILD_DIR)/kernel.elf
BIN = $(BUILD_DIR)/kernel.bin
DUMP = $(BUILD_DIR)/kernel.dump
LD_SCRIPT = $(SRC_DIR)/link.ld

# QEMU Settings
QEMU = qemu-system-riscv64
MACHINE = virt
MEMORY = 256M

# Flags
ASFLAGS = -I$(SRC_DIR) -g
LDFLAGS = -T $(LD_SCRIPT) -nostdlib -g

QEMU_OPTS = -M $(MACHINE) -m $(MEMORY) -kernel $(ELF)

.PHONY: all clean run run-nographic debug dump dtb view-dtb monitor-pci help

all: $(ELF) $(DUMP)

$(BUILD_DIR):
	@mkdir -p $(BUILD_DIR)

# Assemble all found source files
$(BUILD_DIR)/%.o: $(SRC_DIR)/%.S | $(BUILD_DIR)
	@echo "Assembling $<..."
	$(AS) $(ASFLAGS) $< -o $@

# Link object files
$(ELF): $(OBJS)
	@echo "Linking $(ELF)..."
	$(LD) $(LDFLAGS) $(OBJS) -o $(ELF)
	@echo "Build complete: $(ELF)"

# Create binary
$(BIN): $(ELF)
	@echo "Creating binary..."
	$(OBJCOPY) -O binary $(ELF) $(BIN)

# Create disassembly
$(DUMP): $(ELF)
	@echo "Creating disassembly..."
	$(OBJDUMP) -D $(ELF) > $(DUMP)

dump: $(DUMP)

# Run targets
run: $(ELF)
	@echo "Running with PCI GPU..."
	$(QEMU) $(QEMU_OPTS) -device virtio-gpu #-serial stdio -display sdl

run-nographic: $(ELF)
	@echo "Running (no display)..."
	$(QEMU) $(QEMU_OPTS) -device virtio-gpu -serial mon:stdio -nographic

debug: $(ELF)
	@echo "Starting QEMU with GDB server..."
	{ $(QEMU) $(QEMU_OPTS) -s -S; pkill -f my_module; } &
	riscv64-unknown-elf-gdb build/kernel.elf -ex "target remote localhost:1234"

dtb: $(ELF)
	@mkdir -p $(DTB_DIR)
	@echo "Extracting and de-compiling device tree..."
	$(QEMU) $(QEMU_OPTS) -machine dumpdtb=$(DTB_DIR)/virt.dtb -nographic
	dtc -I dtb -O dts -o $(DTB_DIR)/virt.dts $(DTB_DIR)/virt.dtb
	@echo "Device tree source saved to $(DTB_DIR)/virt.dts"

clean:
	@echo "Cleaning..."
	rm -rf $(BUILD_DIR) $(DTB_DIR)

# Help Target
help:
	@echo "================================================================"
	@echo "  RISC-V BARE METAL PROJECT (PCI FOCUS)"
	@echo "================================================================"
	@echo "  BUILD TARGETS:"
	@echo "    make all             - Assemble all .S files and link kernel"
	@echo "    make clean           - Remove build and dtb directories"
	@echo ""
	@echo "  EXECUTION TARGETS:"
	@echo "    make run             - Run kernel in QEMU (PCI GPU + SDL)"
	@echo "    make run-nographic   - Run kernel in QEMU no graphics"
	@echo "    make debug           - Run with GDB server enabled (port 1234)"
	@echo ""
	@echo "  INSPECTION TARGETS:"
	@echo "    make dtb       - Extract Device Tree to dtb/virt.dts"
	@echo "    make dump      - Refresh kernel.dump disassembly"
	@echo ""
	@echo "  MEMORY MAP:"
	@echo "    OpenSBI:       0x80000000 (Required for MCFG/PCI tables)"
	@echo "    Kernel Base:   0x80200000 (Set in link.ld)"
	@echo "    PCI ECAM:      0x30000000 (Refer to dtb/virt.dts)"
	@echo "================================================================"
