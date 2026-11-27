#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#define VGA_WIDTH 80
#define VGA_HEIGHT 25
#define MULTIBOOT_BOOTLOADER_MAGIC 0x2BADB002
#define SHELL_SIZE 128

static volatile uint16_t *const VGA = (uint16_t *)0xB8000;
static size_t cursor_x, cursor_y;
static uint8_t color = 0x0F;
static char shell_line[SHELL_SIZE];
static size_t shell_length;
static bool caps_lock;
static bool left_shift, right_shift;

static inline void outb(uint16_t port, uint8_t value) {
    __asm__ volatile ("outb %0, %1" : : "a"(value), "Nd"(port));
}
static inline uint8_t inb(uint16_t port) {
    uint8_t value;
    __asm__ volatile ("inb %1, %0" : "=a"(value) : "Nd"(port));
    return value;
}
static inline void outw(uint16_t port, uint16_t value) {
    __asm__ volatile ("outw %0, %1" : : "a"(value), "Nd"(port));
}

static void serial_init(void) {
    outb(0x3F9, 0x00); outb(0x3FB, 0x80); outb(0x3F8, 0x03);
    outb(0x3F9, 0x00); outb(0x3FB, 0x03); outb(0x3FA, 0xC7);
    outb(0x3FC, 0x0B);
}
static void serial_putc(char c) {
    unsigned int timeout = 100000;
    while (!(inb(0x3FD) & 0x20) && --timeout) { }
    outb(0x3F8, (uint8_t)c);
}
static void scroll(void) {
    for (size_t y = 1; y < VGA_HEIGHT; ++y)
        for (size_t x = 0; x < VGA_WIDTH; ++x)
            VGA[(y - 1) * VGA_WIDTH + x] = VGA[y * VGA_WIDTH + x];
    for (size_t x = 0; x < VGA_WIDTH; ++x)
        VGA[(VGA_HEIGHT - 1) * VGA_WIDTH + x] = (uint16_t)color << 8 | ' ';
    cursor_y = VGA_HEIGHT - 1;
}
static void putc(char c) {
    if (c == '\r') return;
    if (c == '\n') { cursor_x = 0; ++cursor_y; serial_putc('\r'); serial_putc('\n'); }
    else if (c == '\b') {
        if (cursor_x > 0) --cursor_x;
        else if (cursor_y > 0) { --cursor_y; cursor_x = VGA_WIDTH - 1; }
        VGA[cursor_y * VGA_WIDTH + cursor_x] = (uint16_t)color << 8 | ' ';
        serial_putc('\b'); serial_putc(' '); serial_putc('\b');
        return;
    } else {
        VGA[cursor_y * VGA_WIDTH + cursor_x] = (uint16_t)color << 8 | (uint8_t)c;
        serial_putc(c);
        if (++cursor_x >= VGA_WIDTH) { cursor_x = 0; ++cursor_y; }
    }
    if (cursor_y >= VGA_HEIGHT) scroll();
}
static void puts(const char *s) { while (*s) putc(*s++); }
static void clear_screen(void) {
    for (size_t i = 0; i < VGA_WIDTH * VGA_HEIGHT; ++i) VGA[i] = (uint16_t)color << 8 | ' ';
    cursor_x = cursor_y = 0;
}
static bool equals(const char *a, const char *b) {
    while (*a && *b && *a == *b) { ++a; ++b; }
    return *a == '\0' && *b == '\0';
}
static bool starts_with(const char *text, const char *prefix) {
    while (*prefix) if (*text++ != *prefix++) return false;
    return true;
}
static void print_prompt(void) {
    color = 0x0B; puts("antonio"); color = 0x08; puts("@");
    color = 0x0D; puts("AntonioOS"); color = 0x08; puts(":~$ "); color = 0x0F;
}
static void reboot(void) {
    puts("Restarting...\n");
    uint8_t good = 0x02;
    while (good & 0x02) good = inb(0x64);
    outb(0x64, 0xFE);
    for (;;) __asm__ volatile ("hlt");
}
static void poweroff(void) {
    puts("Shutting down...\n");
    outw(0x604, 0x2000); /* QEMU/Bochs ACPI shutdown */
    outw(0xB004, 0x2000);
    puts("This machine does not support the power-off request. You can safely close it.\n");
}
static void run_command(char *line) {
    while (*line == ' ') ++line;
    if (*line == '\0') return;
    if (equals(line, "help")) {
        puts("AntonioOS commands:\n");
        puts("  help       Show available commands\n  about      About this operating system\n  clear      Clear the screen\n  echo TEXT  Print a message\n  uname      Show system name\n  reboot     Restart the computer\n  poweroff   Shut down (in supported emulators)\n");
    } else if (equals(line, "about")) {
        puts("AntonioOS 0.1 - a tiny x86 hobby operating system.\n");
        puts("Built with GNU Assembly, freestanding C, GRUB, and shell scripts.\n");
    } else if (equals(line, "clear")) clear_screen();
    else if (equals(line, "uname")) puts("AntonioOS 0.1 i386\n");
    else if (starts_with(line, "echo ")) { puts(line + 5); putc('\n'); }
    else if (equals(line, "echo")) putc('\n');
    else if (equals(line, "reboot")) reboot();
    else if (equals(line, "poweroff")) poweroff();
    else { color = 0x0C; puts("Unknown command: "); puts(line); putc('\n'); color = 0x0F; puts("Type 'help' to see what you can do.\n"); }
}

static const char normal_keys[128] = {
    [2]='1',[3]='2',[4]='3',[5]='4',[6]='5',[7]='6',[8]='7',[9]='8',[10]='9',[11]='0',[12]='-',[13]='=',
    [16]='q',[17]='w',[18]='e',[19]='r',[20]='t',[21]='y',[22]='u',[23]='i',[24]='o',[25]='p',[26]='[',[27]=']',
    [30]='a',[31]='s',[32]='d',[33]='f',[34]='g',[35]='h',[36]='j',[37]='k',[38]='l',[39]=';',[40]='\'',
    [41]='`',[43]='\\',[44]='z',[45]='x',[46]='c',[47]='v',[48]='b',[49]='n',[50]='m',[51]=',',[52]='.',[53]='/'
};
static const char shifted_keys[128] = {
    [2]='!',[3]='@',[4]='#',[5]='$',[6]='%',[7]='^',[8]='&',[9]='*',[10]='(',[11]=')',[12]='_',[13]='+',
    [16]='Q',[17]='W',[18]='E',[19]='R',[20]='T',[21]='Y',[22]='U',[23]='I',[24]='O',[25]='P',[26]='{',[27]='}',
    [30]='A',[31]='S',[32]='D',[33]='F',[34]='G',[35]='H',[36]='J',[37]='K',[38]='L',[39]=':',[40]='"',
    [41]='~',[43]='|',[44]='Z',[45]='X',[46]='C',[47]='V',[48]='B',[49]='N',[50]='M',[51]='<',[52]='>',[53]='?'
};
static void keyboard_poll(void) {
    if (!(inb(0x64) & 1)) return;
    uint8_t code = inb(0x60);
    if (code == 0x2A) { left_shift = true; return; }
    if (code == 0x36) { right_shift = true; return; }
    if (code == 0xAA) { left_shift = false; return; }
    if (code == 0xB6) { right_shift = false; return; }
    if (code == 0x3A) { caps_lock = !caps_lock; return; }
    if (code & 0x80) return;
    if (code == 0x1C) {
        putc('\n'); shell_line[shell_length] = '\0'; run_command(shell_line);
        shell_length = 0; print_prompt(); return;
    }
    if (code == 0x0E) {
        if (shell_length) { --shell_length; putc('\b'); }
        return;
    }
    if (code == 0x39) {
        if (shell_length < SHELL_SIZE - 1) { shell_line[shell_length++] = ' '; putc(' '); }
        return;
    }
    if (code >= 128) return;
    bool shifted = left_shift || right_shift;
    char c = normal_keys[code];
    if (shifted) c = shifted_keys[code] ? shifted_keys[code] : c;
    else if (caps_lock && c >= 'a' && c <= 'z') c = (char)(c - 'a' + 'A');
    else if (caps_lock && shifted_keys[code] >= 'A' && shifted_keys[code] <= 'Z') c = (char)(c - 'A' + 'a');
    if (c && shell_length < SHELL_SIZE - 1) { shell_line[shell_length++] = c; putc(c); }
}

void kernel_main(uint32_t magic, uint32_t multiboot_info) {
    (void)multiboot_info;
    serial_init();
    clear_screen();
    color = 0x0B; puts("  ___       _                 ___  ____  "); putc('\n');
    puts(" / _ \\ _ __| |_ ___  _ __  |_ _|/ ___| "); putc('\n');
    puts("| | | | '__| __/ _ \\| '_ \\  | | \\___ \\ "); putc('\n');
    puts("| |_| | |  | || (_) | | | | | |  ___) | "); putc('\n');
    puts(" \\___/|_|   \\__\\___/|_| |_| |___||____/  "); putc('\n');
    color = 0x08; puts("              A small OS with big ideas.\n\n"); color = 0x0F;
    if (magic != MULTIBOOT_BOOTLOADER_MAGIC) {
        color = 0x0C; puts("Boot error: start AntonioOS with a Multiboot loader.\n"); color = 0x0F;
    } else {
        puts("Welcome to AntonioOS 0.1! Type 'help' to get started.\n\n");
    }
    print_prompt();
    for (;;) keyboard_poll();
}
