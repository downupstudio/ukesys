[BITS 16]
[ORG 0x7C00]

KERNEL_OFFSET equ 0x1000

start:
    cli
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x6000
    sti

    mov [boot_drive], dl

    mov ax, 0x4F01
    mov cx, 0x118
    mov bx, 0x8000
    mov es, bx
    xor di, di
    int 0x10

    mov eax, [es:40]
    mov [0x5000], eax
    movzx eax, word [es:16]
    mov [0x5004], eax
    movzx eax, byte [es:25]
    mov [0x5008], eax

    xor ax, ax
    mov es, ax

    mov ax, 0x4F02
    mov bx, 0x118 + 0x4000
    int 0x10

    mov ax, 0x2401
    int 0x15

    mov bx, KERNEL_OFFSET
    mov al, 16
    mov ch, 0
    mov cl, 2
    mov dh, 0
    mov dl, [boot_drive]
    call disk_load

    cli
    lgdt [gdt_descriptor]
    mov eax, cr0
    or eax, 0x1
    mov cr0, eax
    jmp CODE_SEG:init_pm

[BITS 32]
init_pm:
    mov ax, DATA_SEG
    mov ds, ax
    mov ss, ax
    mov es, ax
    mov fs, ax
    mov gs, ax

    mov ebp, 0x90000
    mov esp, ebp

    jmp 0x08:KERNEL_OFFSET

[BITS 16]
disk_load:
    pusha
    mov ah, 0x02
    int 0x13
    jc  disk_error
    popa
    ret
disk_error:
    hlt
    jmp disk_error

boot_drive: db 0

gdt_start:
    dq 0x0000000000000000
gdt_code:
    dq 0x00CF9A000000FFFF
gdt_data:
    dq 0x00CF92000000FFFF
gdt_end:

gdt_descriptor:
    dw gdt_end - gdt_start - 1
    dd gdt_start

CODE_SEG equ gdt_code - gdt_start
DATA_SEG equ gdt_data - gdt_start

times 510 - ($ - $$) db 0
dw 0xAA55