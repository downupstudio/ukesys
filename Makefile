ASM   := nasm
QEMU  := qemu-system-x86_64
BUILD := build

all: $(BUILD)/ukesys.img

$(BUILD):
	mkdir -p $(BUILD)

$(BUILD)/boot.bin: boot/boot.asm | $(BUILD)
	$(ASM) -f bin $< -o $@

$(BUILD)/kernel.bin: kernel/kernel.asm | $(BUILD)
	$(ASM) -f bin $< -o $@

$(BUILD)/ukesys.img: $(BUILD)/boot.bin $(BUILD)/kernel.bin
	dd if=/dev/zero of=$@ bs=512 count=2880 status=none
	dd if=$(BUILD)/boot.bin of=$@ conv=notrunc status=none
	dd if=$(BUILD)/kernel.bin of=$@ bs=512 seek=1 conv=notrunc status=none

run: $(BUILD)/ukesys.img
	$(QEMU) -drive format=raw,file=$<,if=floppy

clean:
	rm -rf $(BUILD)

.PHONY: all run clean