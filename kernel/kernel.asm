[BITS 32]
[ORG 0x1000]

start:
    mov eax, 0x80000000
    cpuid
    cmp eax, 0x80000001
    jb .no_64bit
    mov eax, 0x80000001
    cpuid
    test edx, 1 << 29
    jz .no_64bit

    mov edi, 0x70000
    mov cr3, edi
    xor eax, eax
    mov ecx, 4096 * 3
    rep stosd
    mov edi, cr3

    mov dword [edi], 0x71003
    mov dword [edi + 0x1000], 0x72003
    mov dword [edi + 0x2000], 0x00000083

    mov eax, cr4
    or eax, 1 << 5
    mov cr4, eax

    mov ecx, 0xC0000080
    rdmsr
    or eax, 1 << 8
    wrmsr

    mov eax, cr0
    or eax, 0x80000001
    mov cr0, eax

    lgdt [gdt64_descriptor]
    jmp 0x08:long_mode

.no_64bit:
    mov edi, 0xB8000
    mov esi, msg_err
.print_err:
    lodsb
    test al, al
    jz .err_hang
    mov ah, 0x0C
    mov [edi], ax
    add edi, 2
    jmp .print_err
.err_hang:
    hlt
    jmp .err_hang

[BITS 64]
long_mode:
    mov ax, 0x10
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax

    mov qword [cursor_pos], 0
    call update_hardware_cursor

    mov rsi, msg_1
    call print
    mov rsi, msg_2
    call print

.hang:
    hlt
    jmp .hang

print:
    lodsb
    test al, al
    jz .done
    call putchar
    jmp print
.done:
    ret

putchar:
    cmp al, 10
    je .newline

    mov rbx, [cursor_pos]
    mov rdi, 0xB8000
    add rdi, rbx

    mov ah, 0x0F
    mov [rdi], ax

    add qword [cursor_pos], 2
    call update_hardware_cursor
    jmp .check_scroll

.newline:
    mov rax, [cursor_pos]
    xor rdx, rdx
    mov rcx, 160
    div rcx
    inc rax
    mul rcx
    mov [cursor_pos], rax
    
    call update_hardware_cursor

.check_scroll:
    cmp qword [cursor_pos], 80 * 25 * 2
    jb .done
    call scroll_screen
.done:
    ret

scroll_screen:
    mov rsi, 0xB8000 + 160
    mov rdi, 0xB8000
    mov rcx, 80 * 24
    rep movsw

    mov rdi, 0xB8000 + (80 * 24 * 2)
    mov rcx, 80
    mov ax, 0x0F20
    rep stosw

    sub qword [cursor_pos], 160
    call update_hardware_cursor
    ret

update_hardware_cursor:
    mov rax, [cursor_pos]
    shr rax, 1
    mov rbx, rax

    mov dx, 0x3D4
    mov al, 0x0E
    out dx, al

    mov dx, 0x3D5
    mov rax, rbx
    shr rax, 8
    out dx, al

    mov dx, 0x3D4
    mov al, 0x0F
    out dx, al

    mov dx, 0x3D5
    mov rax, rbx
    out dx, al
    ret

[BITS 32]
gdt64_start:
    dq 0x0000000000000000
gdt64_code:
    dq 0x00209A0000000000
gdt64_data:
    dq 0x0000920000000000
gdt64_end:

gdt64_descriptor:
    dw gdt64_end - gdt64_start - 1
    dd gdt64_start

msg_1: db "ukesys terminal initialized.", 10, 0
msg_2: db "Newlines and scrolling work!", 10, 0
msg_err: db "Error: CPU does not support 64-bit!", 0

cursor_pos: dq 0