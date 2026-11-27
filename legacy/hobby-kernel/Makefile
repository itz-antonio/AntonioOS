CC ?= gcc
LD ?= ld
AS ?= as
CFLAGS := -m32 -std=gnu11 -O2 -Wall -Wextra -Werror -ffreestanding -fno-builtin -fno-stack-protector -fno-pic -fno-pie -fno-asynchronous-unwind-tables -fno-unwind-tables
ASFLAGS := --32
LDFLAGS := -m elf_i386 -T linker.ld -nostdlib
BUILD := build
ISO_ROOT := $(BUILD)/iso

.PHONY: all iso run clean check
all: iso

$(BUILD):
	mkdir -p $(BUILD)

$(BUILD)/boot.o: boot/boot.S | $(BUILD)
	$(AS) $(ASFLAGS) $< -o $@

$(BUILD)/kernel.o: kernel/kernel.c | $(BUILD)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD)/antonios.elf: $(BUILD)/boot.o $(BUILD)/kernel.o linker.ld
	$(LD) $(LDFLAGS) -o $@ $(BUILD)/boot.o $(BUILD)/kernel.o

iso: $(BUILD)/antonios.elf
	mkdir -p $(ISO_ROOT)/boot/grub
	cp $(BUILD)/antonios.elf $(ISO_ROOT)/boot/antonios.elf
	cp boot/grub.cfg $(ISO_ROOT)/boot/grub/grub.cfg
	@if command -v xorriso >/dev/null 2>&1; then \
		grub-mkrescue -o $(BUILD)/AntonioOS.iso $(ISO_ROOT); \
	else \
		grub-mkimage -O i386-pc-eltorito -o $(ISO_ROOT)/boot/grub/eltorito.img -p /boot/grub biosdisk iso9660 multiboot configfile normal; \
		genisoimage -quiet -R -b boot/grub/eltorito.img -no-emul-boot -boot-load-size 4 -boot-info-table -o $(BUILD)/AntonioOS.iso $(ISO_ROOT); \
	fi

check: $(BUILD)/antonios.elf
	grub-file --is-x86-multiboot $(BUILD)/antonios.elf

run: iso
	qemu-system-i386 -cdrom $(BUILD)/AntonioOS.iso -m 64M

clean:
	rm -rf $(BUILD)
