[bits 64]

%define TOK_EOF     0
%define TOK_NUM     1
%define TOK_IDENT   2
%define TOK_COLON   3
%define TOK_LPAREN  4
%define TOK_RPAREN  5
%define TOK_ARROW   6
%define TOK_NEWLINE 7
%define TOK_OP      8
%define TOK_COMMA   9
%define TOK_INDENT  10
%define TOK_CMP     11
%define TOK_STR     12
%define sym_table   0x300000
%define str_pool    0x310000
%define func_table  0x320000

ukec_lex:
    xor rcx, rcx
    mov r10, 1
    mov qword [str_pool_ptr], str_pool

.next_char:
    test r10, r10
    jz .line_body

    xor rdx, rdx
.indent_loop:
    movzx rax, byte [rsi]
    cmp al, ' '
    jne .indent_done
    inc rdx
    inc rsi
    jmp .indent_loop

.indent_done:
    test al, al
    jz .done
    cmp al, 13
    je .skip_bol
    cmp al, 10
    je .skip_bol

    mov qword [rdi], TOK_INDENT
    mov [rdi + 8], rdx
    mov qword [rdi + 16], rdx
    add rdi, 24
    inc rcx
    xor r10, r10
    jmp .line_body

.skip_bol:
    inc rsi
    jmp .next_char

.line_body:
    movzx rax, byte [rsi]
    test al, al
    jz .done

    cmp al, ' '
    je .skip
    cmp al, 9
    je .skip
    cmp al, 13
    je .skip

    cmp al, 10
    je .tok_newline

    cmp al, '"'
    je .tok_string

    cmp al, ':'
    je .tok_colon

    cmp al, ','
    je .tok_comma

    cmp al, '('
    je .tok_lparen

    cmp al, ')'
    je .tok_rparen

    cmp al, '-'
    je .check_arrow

    cmp al, '='
    je .check_eq

    cmp al, '!'
    je .check_neq

    cmp al, '<'
    je .check_lt

    cmp al, '>'
    je .check_gt

    cmp al, '+'
    je .tok_op
    cmp al, '*'
    je .tok_op
    cmp al, '/'
    je .tok_op

    cmp al, '0'
    jb .check_ident
    cmp al, '9'
    jbe .tok_number

.check_ident:
    cmp al, '_'
    je .tok_ident
    cmp al, 'A'
    jb .unknown
    cmp al, 'Z'
    jbe .tok_ident
    cmp al, 'a'
    jb .unknown
    cmp al, 'z'
    jbe .tok_ident

.unknown:
    inc rsi
    jmp .next_char

.skip:
    inc rsi
    jmp .next_char

.tok_string:
    inc rsi
    mov r11, [str_pool_ptr]
    mov rdx, r11
.str_loop:
    movzx rax, byte [rsi]
    test al, al
    jz .str_done
    cmp al, 10
    je .str_done
    cmp al, '"'
    je .str_end_quote
    mov [r11], al
    inc r11
    inc rsi
    jmp .str_loop
.str_end_quote:
    inc rsi
.str_done:
    mov byte [r11], 0
    mov r8, r11
    sub r8, rdx
    inc r11
    mov [str_pool_ptr], r11
    mov qword [rdi], TOK_STR
    mov [rdi + 8], rdx
    mov [rdi + 16], r8
    add rdi, 24
    inc rcx
    jmp .next_char

.tok_newline:
    mov qword [rdi], TOK_NEWLINE
    mov qword [rdi + 8], 10
    mov qword [rdi + 16], 1
    add rdi, 24
    inc rcx
    inc rsi
    mov r10, 1
    jmp .next_char

.tok_colon:
    mov qword [rdi], TOK_COLON
    mov qword [rdi + 8], ':'
    mov qword [rdi + 16], 1
    add rdi, 24
    inc rcx
    inc rsi
    jmp .next_char

.tok_comma:
    mov qword [rdi], TOK_COMMA
    mov qword [rdi + 8], ','
    mov qword [rdi + 16], 1
    add rdi, 24
    inc rcx
    inc rsi
    jmp .next_char

.tok_lparen:
    mov qword [rdi], TOK_LPAREN
    mov qword [rdi + 8], '('
    mov qword [rdi + 16], 1
    add rdi, 24
    inc rcx
    inc rsi
    jmp .next_char

.tok_rparen:
    mov qword [rdi], TOK_RPAREN
    mov qword [rdi + 8], ')'
    mov qword [rdi + 16], 1
    add rdi, 24
    inc rcx
    inc rsi
    jmp .next_char

.check_arrow:
    cmp byte [rsi + 1], '>'
    jne .tok_op
    mov qword [rdi], TOK_ARROW
    mov qword [rdi + 8], 0
    mov qword [rdi + 16], 2
    add rdi, 24
    inc rcx
    add rsi, 2
    jmp .next_char

.check_eq:
    cmp byte [rsi + 1], '='
    jne .tok_op
    mov qword [rdi], TOK_CMP
    mov qword [rdi + 8], '='
    mov qword [rdi + 16], 2
    add rdi, 24
    inc rcx
    add rsi, 2
    jmp .next_char

.check_neq:
    cmp byte [rsi + 1], '='
    jne .unknown
    mov qword [rdi], TOK_CMP
    mov qword [rdi + 8], '!'
    mov qword [rdi + 16], 2
    add rdi, 24
    inc rcx
    add rsi, 2
    jmp .next_char

.check_lt:
    cmp byte [rsi + 1], '='
    jne .tok_lt
    mov qword [rdi], TOK_CMP
    mov qword [rdi + 8], 'L'
    mov qword [rdi + 16], 2
    add rdi, 24
    inc rcx
    add rsi, 2
    jmp .next_char
.tok_lt:
    mov qword [rdi], TOK_CMP
    mov qword [rdi + 8], '<'
    mov qword [rdi + 16], 1
    add rdi, 24
    inc rcx
    inc rsi
    jmp .next_char

.check_gt:
    cmp byte [rsi + 1], '='
    jne .tok_gt
    mov qword [rdi], TOK_CMP
    mov qword [rdi + 8], 'G'
    mov qword [rdi + 16], 2
    add rdi, 24
    inc rcx
    add rsi, 2
    jmp .next_char
.tok_gt:
    mov qword [rdi], TOK_CMP
    mov qword [rdi + 8], '>'
    mov qword [rdi + 16], 1
    add rdi, 24
    inc rcx
    inc rsi
    jmp .next_char

.tok_op:
    mov qword [rdi], TOK_OP
    mov [rdi + 8], rax
    mov qword [rdi + 16], 1
    add rdi, 24
    inc rcx
    inc rsi
    jmp .next_char

.tok_number:
    xor rdx, rdx
    mov r8, rsi
.num_loop:
    movzx rax, byte [rsi]
    cmp al, '0'
    jb .num_done
    cmp al, '9'
    ja .num_done
    sub al, '0'
    imul rdx, rdx, 10
    add rdx, rax
    inc rsi
    jmp .num_loop
.num_done:
    mov r9, rsi
    sub r9, r8
    mov qword [rdi], TOK_NUM
    mov [rdi + 8], rdx
    mov [rdi + 16], r9
    add rdi, 24
    inc rcx
    jmp .next_char

.tok_ident:
    mov rdx, rsi
.ident_loop:
    movzx rax, byte [rsi]
    cmp al, '_'
    je .ident_cont
    cmp al, '0'
    jb .ident_done
    cmp al, '9'
    jbe .ident_cont
    cmp al, 'A'
    jb .ident_done
    cmp al, 'Z'
    jbe .ident_cont
    cmp al, 'a'
    jb .ident_done
    cmp al, 'z'
    jbe .ident_cont
    jmp .ident_done
.ident_cont:
    inc rsi
    jmp .ident_loop
.ident_done:
    mov r8, rsi
    sub r8, rdx
    mov qword [rdi], TOK_IDENT
    mov [rdi + 8], rdx
    mov [rdi + 16], r8
    add rdi, 24
    inc rcx
    jmp .next_char

.done:
    mov qword [rdi], TOK_EOF
    mov qword [rdi + 8], 0
    mov qword [rdi + 16], 0
    mov rax, rcx
    ret

ukec_find_var:
    xor rcx, rcx
    mov r8, sym_table
.loop:
    cmp rcx, [sym_count]
    jae .not_found
    cmp rdx, [r8 + 8]
    jne .next
    push rcx
    push rsi
    push rdi
    mov rdi, [r8]
    mov rcx, rdx
    repe cmpsb
    pop rdi
    pop rsi
    pop rcx
    je .found
.next:
    add r8, 32
    inc rcx
    jmp .loop
.found:
    mov rax, r8
    ret
.not_found:
    xor rax, rax
    ret

ukec_find_ext:
    mov r8, ext_table
.loop:
    mov rax, [r8]
    test rax, rax
    jz .not_found
    cmp rdx, [r8 + 8]
    jne .next
    push rsi
    push rdi
    mov rdi, rax
    mov rcx, rdx
    repe cmpsb
    pop rdi
    pop rsi
    je .found
.next:
    add r8, 24
    jmp .loop
.found:
    mov rax, [r8 + 16]
    ret
.not_found:
    xor rax, rax
    ret

ukec_find_func:
    xor rcx, rcx
    mov r8, func_table
.loop:
    cmp rcx, [func_count]
    jae .not_found
    cmp rdx, [r8 + 8]
    jne .next
    push rcx
    push rsi
    push rdi
    mov rdi, [r8]
    mov rcx, rdx
    repe cmpsb
    pop rdi
    pop rsi
    pop rcx
    je .found
.next:
    add r8, 24
    inc rcx
    jmp .loop
.found:
    mov rax, [r8 + 16]
    ret
.not_found:
    xor rax, rax
    ret

ukec_check_type:
    cmp qword [rsi], TOK_IDENT
    jne .bad
    cmp qword [rsi + 16], 3
    jne .bad
    mov rax, [rsi + 8]
    cmp byte [rax], 'i'
    jne .check_ptr
    cmp word [rax + 1], 0x3436
    je .good
.check_ptr:
    cmp byte [rax], 'p'
    jne .check_str
    cmp word [rax + 1], 0x7274
    je .good
.check_str:
    cmp byte [rax], 's'
    jne .bad
    cmp word [rax + 1], 0x7274
    jne .bad
.good:
    mov rax, 1
    ret
.bad:
    xor rax, rax
    ret

ukec_compile:
    push r12
    push r13
    mov qword [func_count], 0
    mov qword [main_addr], 0

.fn_loop:
    mov rax, [rsi]
    cmp rax, TOK_EOF
    je .fn_done
    cmp rax, TOK_NEWLINE
    jne .check_fn_head
    add rsi, 24
    jmp .fn_loop

.check_fn_head:
    cmp rax, TOK_INDENT
    jne .err
    cmp qword [rsi + 8], 0
    jne .err
    add rsi, 24

    cmp qword [rsi], TOK_IDENT
    jne .err
    cmp qword [rsi + 16], 2
    jne .err
    mov rax, [rsi + 8]
    cmp word [rax], 0x6E66
    jne .err
    add rsi, 24

    cmp qword [rsi], TOK_IDENT
    jne .err
    mov r14, [rsi + 8]
    mov r15, [rsi + 16]
    add rsi, 24

    mov rax, [func_count]
    lea rax, [rax + rax * 2]
    shl rax, 3
    add rax, func_table
    mov [rax], r14
    mov [rax + 8], r15
    mov [rax + 16], rdi
    inc qword [func_count]

    cmp r15, 4
    jne .not_main
    cmp dword [r14], 0x6E69616D
    jne .not_main
    mov [main_addr], rdi
.not_main:

    mov qword [sym_count], 0
    mov qword [stack_pos], 0

    mov dword [rdi], 0xE5894855
    mov word [rdi + 4], 0x8148
    mov byte [rdi + 6], 0xEC
    mov dword [rdi + 7], 256
    add rdi, 11

    cmp qword [rsi], TOK_LPAREN
    jne .err
    add rsi, 24

    xor r12, r12
    cmp qword [rsi], TOK_RPAREN
    jne .param_loop
    add rsi, 24
    jmp .after_params

.param_loop:
    xor r10, r10
    cmp qword [rsi], TOK_IDENT
    jne .err
    cmp qword [rsi + 16], 3
    jne .param_name
    mov rax, [rsi + 8]
    cmp word [rax], 0x756D
    jne .param_name
    cmp byte [rax + 2], 't'
    jne .param_name
    mov r10, 1
    add rsi, 24

.param_name:
    cmp qword [rsi], TOK_IDENT
    jne .err
    mov r8, [rsi + 8]
    mov r9, [rsi + 16]
    add rsi, 24

    cmp qword [rsi], TOK_COLON
    jne .err
    add rsi, 24

    push r8
    push r9
    push r10
    call ukec_check_type
    pop r10
    pop r9
    pop r8
    test rax, rax
    jz .err
    add rsi, 24

    add qword [stack_pos], 8
    mov rax, [sym_count]
    shl rax, 5
    add rax, sym_table
    mov [rax], r8
    mov [rax + 8], r9
    mov rdx, [stack_pos]
    mov [rax + 16], rdx
    mov [rax + 24], r10
    inc qword [sym_count]

    neg dl
    cmp r12, 0
    je .spill_rdi
    cmp r12, 1
    je .spill_rsi
    cmp r12, 2
    je .spill_rdx
    cmp r12, 3
    je .spill_rcx
    cmp r12, 4
    je .spill_r8
    cmp r12, 5
    je .spill_r9
    jmp .err

.spill_rdi:
    mov byte [rdi], 0x48
    mov byte [rdi + 1], 0x89
    mov byte [rdi + 2], 0x7D
    mov [rdi + 3], dl
    add rdi, 4
    jmp .next_param
.spill_rsi:
    mov byte [rdi], 0x48
    mov byte [rdi + 1], 0x89
    mov byte [rdi + 2], 0x75
    mov [rdi + 3], dl
    add rdi, 4
    jmp .next_param
.spill_rdx:
    mov byte [rdi], 0x48
    mov byte [rdi + 1], 0x89
    mov byte [rdi + 2], 0x55
    mov [rdi + 3], dl
    add rdi, 4
    jmp .next_param
.spill_rcx:
    mov byte [rdi], 0x48
    mov byte [rdi + 1], 0x89
    mov byte [rdi + 2], 0x4D
    mov [rdi + 3], dl
    add rdi, 4
    jmp .next_param
.spill_r8:
    mov byte [rdi], 0x4C
    mov byte [rdi + 1], 0x89
    mov byte [rdi + 2], 0x45
    mov [rdi + 3], dl
    add rdi, 4
    jmp .next_param
.spill_r9:
    mov byte [rdi], 0x4C
    mov byte [rdi + 1], 0x89
    mov byte [rdi + 2], 0x4D
    mov [rdi + 3], dl
    add rdi, 4

.next_param:
    inc r12
    cmp qword [rsi], TOK_COMMA
    jne .check_param_end
    add rsi, 24
    jmp .param_loop

.check_param_end:
    cmp qword [rsi], TOK_RPAREN
    jne .err
    add rsi, 24

.after_params:
    cmp qword [rsi], TOK_ARROW
    jne .err
    add rsi, 24

    call ukec_check_type
    test rax, rax
    jz .err
    add rsi, 24

    cmp qword [rsi], TOK_COLON
    jne .err
    add rsi, 24

    cmp qword [rsi], TOK_NEWLINE
    jne .err
    add rsi, 24

    mov r13, 4
    call .parse_block
    test rax, rax
    jz .err

    mov dword [rdi], 0x5DEC8948
    mov byte [rdi + 4], 0xC3
    add rdi, 5
    jmp .fn_loop

.fn_done:
    mov rax, [main_addr]
    test rax, rax
    jz .err
    pop r13
    pop r12
    ret

.err:
    pop r13
    pop r12
    xor rax, rax
    ret

.parse_block:
.block_loop:
    mov rax, [rsi]
    cmp rax, TOK_EOF
    je .block_end
    cmp rax, TOK_NEWLINE
    jne .check_indent
    add rsi, 24
    jmp .block_loop

.check_indent:
    cmp rax, TOK_INDENT
    jne .block_err
    mov rax, [rsi + 8]
    cmp rax, r13
    jb .block_end
    ja .block_err
    add rsi, 24

    cmp qword [rsi], TOK_IDENT
    jne .block_err
    mov rbx, [rsi + 8]
    mov rcx, [rsi + 16]

    cmp rcx, 2
    jne .not_if
    cmp word [rbx], 0x6669
    jne .not_if
    add rsi, 24
    call .parse_cond
    test rax, rax
    jz .block_err
    push rax
    cmp qword [rsi], TOK_COLON
    jne .if_fail
    add rsi, 24
    cmp qword [rsi], TOK_NEWLINE
    jne .if_fail
    add rsi, 24
    add r13, 4
    call .parse_block
    sub r13, 4
    test rax, rax
    jz .if_fail

    cmp qword [rsi], TOK_INDENT
    jne .if_no_else
    cmp [rsi + 8], r13
    jne .if_no_else
    cmp qword [rsi + 24], TOK_IDENT
    jne .if_no_else
    cmp qword [rsi + 40], 4
    jne .if_no_else
    mov rax, [rsi + 32]
    cmp dword [rax], 0x65736C65
    jne .if_no_else

    mov byte [rdi], 0xE9
    mov dword [rdi + 1], 0
    lea rcx, [rdi + 1]
    add rdi, 5

    pop rdx
    mov rax, rdi
    sub rax, rdx
    sub rax, 4
    mov [rdx], eax

    push rcx
    add rsi, 48
    cmp qword [rsi], TOK_COLON
    jne .if_fail
    add rsi, 24
    cmp qword [rsi], TOK_NEWLINE
    jne .if_fail
    add rsi, 24
    add r13, 4
    call .parse_block
    sub r13, 4
    pop rdx
    test rax, rax
    jz .block_err
    mov rax, rdi
    sub rax, rdx
    sub rax, 4
    mov [rdx], eax
    jmp .block_loop

.if_no_else:
    pop rdx
    mov rax, rdi
    sub rax, rdx
    sub rax, 4
    mov [rdx], eax
    jmp .block_loop

.if_fail:
    pop rax
    jmp .block_err

.not_if:
    cmp rcx, 5
    jne .not_while
    cmp dword [rbx], 0x6C696877
    jne .not_while
    cmp byte [rbx + 4], 'e'
    jne .not_while
    add rsi, 24
    push rdi
    call .parse_cond
    test rax, rax
    jz .while_fail_1
    push rax
    cmp qword [rsi], TOK_COLON
    jne .while_fail_2
    add rsi, 24
    cmp qword [rsi], TOK_NEWLINE
    jne .while_fail_2
    add rsi, 24
    add r13, 4
    call .parse_block
    sub r13, 4
    pop rdx
    pop rcx
    test rax, rax
    jz .block_err

    mov byte [rdi], 0xE9
    mov rax, rcx
    sub rax, rdi
    sub rax, 5
    mov [rdi + 1], eax
    add rdi, 5

    mov rax, rdi
    sub rax, rdx
    sub rax, 4
    mov [rdx], eax
    jmp .block_loop

.while_fail_2:
    pop rax
.while_fail_1:
    pop rax
    jmp .block_err

.not_while:
    cmp rcx, 3
    jne .not_let_mut
    cmp word [rbx], 0x656C
    jne .check_mut
    cmp byte [rbx + 2], 't'
    jne .check_mut
    xor r14, r14
    jmp .parse_decl

.check_mut:
    cmp word [rbx], 0x756D
    jne .not_let_mut
    cmp byte [rbx + 2], 't'
    jne .not_let_mut
    mov r14, 1

.parse_decl:
    add rsi, 24
    cmp qword [rsi], TOK_IDENT
    jne .block_err
    mov r15, [rsi + 8]
    mov r11, [rsi + 16]
    add rsi, 24

    push rsi
    push rdi
    mov rsi, r15
    mov rdx, r11
    call ukec_find_var
    pop rdi
    pop rsi
    test rax, rax
    jnz .block_err

    cmp qword [rsi], TOK_COLON
    jne .block_err
    add rsi, 24

    call ukec_check_type
    test rax, rax
    jz .block_err
    add rsi, 24

    cmp qword [rsi], TOK_OP
    jne .block_err
    cmp qword [rsi + 8], '='
    jne .block_err
    add rsi, 24

    add qword [stack_pos], 8
    mov rax, [sym_count]
    shl rax, 5
    add rax, sym_table
    mov [rax], r15
    mov [rax + 8], r11
    mov rdx, [stack_pos]
    mov [rax + 16], rdx
    mov [rax + 24], r14
    inc qword [sym_count]

    push rdx
    call .parse_expr
    pop rdx
    test rax, rax
    jz .block_err

    mov byte [rdi], 0x48
    mov byte [rdi + 1], 0x89
    mov byte [rdi + 2], 0x45
    neg dl
    mov [rdi + 3], dl
    add rdi, 4
    jmp .block_loop

.not_let_mut:
    cmp rcx, 6
    jne .check_call_stmt
    cmp dword [rbx], 0x75746572
    jne .check_call_stmt
    cmp word [rbx + 4], 0x6E72
    jne .check_call_stmt

    add rsi, 24
    call .parse_expr
    test rax, rax
    jz .block_err

    mov dword [rdi], 0x5DEC8948
    mov byte [rdi + 4], 0xC3
    add rdi, 5
    jmp .block_loop

.check_call_stmt:
    cmp qword [rsi + 24], TOK_LPAREN
    jne .check_assign
    call .emit_call
    test rax, rax
    jz .block_err
    jmp .block_loop

.check_assign:
    push rsi
    push rdi
    mov rsi, rbx
    mov rdx, rcx
    call ukec_find_var
    pop rdi
    pop rsi
    test rax, rax
    jz .block_err

    cmp qword [rax + 24], 1
    jne .block_err

    mov rdx, [rax + 16]
    add rsi, 24

    cmp qword [rsi], TOK_OP
    jne .block_err
    cmp qword [rsi + 8], '='
    jne .block_err
    add rsi, 24

    push rdx
    call .parse_expr
    pop rdx
    test rax, rax
    jz .block_err

    mov byte [rdi], 0x48
    mov byte [rdi + 1], 0x89
    mov byte [rdi + 2], 0x45
    neg dl
    mov [rdi + 3], dl
    add rdi, 4
    jmp .block_loop

.block_end:
    mov rax, 1
    ret

.block_err:
    xor rax, rax
    ret

.parse_cond:
    call .parse_expr
    test rax, rax
    jz .cond_err

    mov byte [rdi], 0x50
    inc rdi

    cmp qword [rsi], TOK_CMP
    jne .cond_err
    mov r9, [rsi + 8]
    add rsi, 24

    push r9
    call .parse_expr
    pop r9
    test rax, rax
    jz .cond_err

    mov dword [rdi], 0x58C28948
    mov word [rdi + 4], 0x3948
    mov byte [rdi + 6], 0xD0
    add rdi, 7

    mov byte [rdi], 0x0F
    cmp r9, '='
    je .jcc_ne
    cmp r9, '!'
    je .jcc_e
    cmp r9, '<'
    je .jcc_ge
    cmp r9, '>'
    je .jcc_le
    cmp r9, 'L'
    je .jcc_g
    cmp r9, 'G'
    je .jcc_l
    jmp .cond_err

.jcc_ne:
    mov byte [rdi + 1], 0x85
    jmp .jcc_finish
.jcc_e:
    mov byte [rdi + 1], 0x84
    jmp .jcc_finish
.jcc_ge:
    mov byte [rdi + 1], 0x8D
    jmp .jcc_finish
.jcc_le:
    mov byte [rdi + 1], 0x8E
    jmp .jcc_finish
.jcc_g:
    mov byte [rdi + 1], 0x8F
    jmp .jcc_finish
.jcc_l:
    mov byte [rdi + 1], 0x8C

.jcc_finish:
    mov dword [rdi + 2], 0
    lea rax, [rdi + 2]
    add rdi, 6
    ret

.cond_err:
    xor rax, rax
    ret

.emit_call:
    push rsi
    push rdi
    mov rdx, [rsi + 16]
    mov rsi, [rsi + 8]
    call ukec_find_ext
    pop rdi
    pop rsi
    test rax, rax
    jnz .call_target_ok

    push rsi
    push rdi
    mov rdx, [rsi + 16]
    mov rsi, [rsi + 8]
    call ukec_find_func
    pop rdi
    pop rsi
    test rax, rax
    jz .call_err

.call_target_ok:
    push rax
    add rsi, 48
    xor r12, r12

    cmp qword [rsi], TOK_RPAREN
    jne .arg_loop
    add rsi, 24
    jmp .emit_call_instr

.arg_loop:
    push r12
    call .parse_expr
    pop r12
    test rax, rax
    jz .call_err_pop

    mov byte [rdi], 0x50
    inc rdi
    inc r12
    cmp r12, 6
    ja .call_err_pop

    cmp qword [rsi], TOK_COMMA
    jne .check_rparen
    add rsi, 24
    jmp .arg_loop

.check_rparen:
    cmp qword [rsi], TOK_RPAREN
    jne .call_err_pop
    add rsi, 24

.pop_args:
    test r12, r12
    jz .emit_call_instr
    dec r12
    cmp r12, 5
    je .pop_r9
    cmp r12, 4
    je .pop_r8
    cmp r12, 3
    je .pop_rcx
    cmp r12, 2
    je .pop_rdx
    cmp r12, 1
    je .pop_rsi
    mov byte [rdi], 0x5F
    inc rdi
    jmp .pop_args
.pop_rsi:
    mov byte [rdi], 0x5E
    inc rdi
    jmp .pop_args
.pop_rdx:
    mov byte [rdi], 0x5A
    inc rdi
    jmp .pop_args
.pop_rcx:
    mov byte [rdi], 0x59
    inc rdi
    jmp .pop_args
.pop_r8:
    mov word [rdi], 0x5841
    add rdi, 2
    jmp .pop_args
.pop_r9:
    mov word [rdi], 0x5941
    add rdi, 2
    jmp .pop_args

.emit_call_instr:
    pop rax
    mov byte [rdi], 0x48
    mov byte [rdi + 1], 0xB8
    mov [rdi + 2], rax
    add rdi, 10
    mov word [rdi], 0xD0FF
    add rdi, 2
    mov rax, 1
    ret

.call_err_pop:
    pop rax
.call_err:
    xor rax, rax
    ret

.parse_expr:
    mov rax, [rsi]
    cmp rax, TOK_NUM
    je .first_imm
    cmp rax, TOK_STR
    je .first_imm
    cmp rax, TOK_IDENT
    je .first_ident
    xor rax, rax
    ret

.first_imm:
    mov rax, [rsi + 8]
    mov byte [rdi], 0x48
    mov byte [rdi + 1], 0xB8
    mov [rdi + 2], rax
    add rdi, 10
    add rsi, 24
    jmp .expr_loop

.first_ident:
    cmp qword [rsi + 24], TOK_LPAREN
    jne .first_var
    call .emit_call
    test rax, rax
    jz .expr_err
    jmp .expr_loop

.first_var:
    push rsi
    push rdi
    mov rdx, [rsi + 16]
    mov rsi, [rsi + 8]
    call ukec_find_var
    pop rdi
    pop rsi
    test rax, rax
    jz .expr_err
    mov rdx, [rax + 16]
    mov byte [rdi], 0x48
    mov byte [rdi + 1], 0x8B
    mov byte [rdi + 2], 0x45
    neg dl
    mov [rdi + 3], dl
    add rdi, 4
    add rsi, 24

.expr_loop:
    cmp qword [rsi], TOK_OP
    jne .expr_ok
    mov r8, [rsi + 8]
    add rsi, 24

    mov rax, [rsi]
    cmp rax, TOK_NUM
    je .next_imm
    cmp rax, TOK_STR
    je .next_imm
    cmp rax, TOK_IDENT
    je .next_ident
    jmp .expr_err

.next_imm:
    mov rax, [rsi + 8]
    mov byte [rdi], 0x48
    mov byte [rdi + 1], 0xBA
    mov [rdi + 2], rax
    add rdi, 10
    add rsi, 24
    jmp .emit_op

.next_ident:
    push r8
    push rsi
    push rdi
    mov rdx, [rsi + 16]
    mov rsi, [rsi + 8]
    call ukec_find_var
    pop rdi
    pop rsi
    pop r8
    test rax, rax
    jz .expr_err
    mov rdx, [rax + 16]
    mov byte [rdi], 0x48
    mov byte [rdi + 1], 0x8B
    mov byte [rdi + 2], 0x55
    neg dl
    mov [rdi + 3], dl
    add rdi, 4
    add rsi, 24

.emit_op:
    cmp r8, '+'
    je .emit_add
    cmp r8, '-'
    je .emit_sub
    cmp r8, '*'
    je .emit_mul
    jmp .expr_err

.emit_add:
    mov byte [rdi], 0x48
    mov byte [rdi + 1], 0x01
    mov byte [rdi + 2], 0xD0
    add rdi, 3
    jmp .expr_loop

.emit_sub:
    mov byte [rdi], 0x48
    mov byte [rdi + 1], 0x29
    mov byte [rdi + 2], 0xD0
    add rdi, 3
    jmp .expr_loop

.emit_mul:
    mov byte [rdi], 0x48
    mov byte [rdi + 1], 0x0F
    mov byte [rdi + 2], 0xAF
    mov byte [rdi + 3], 0xC2
    add rdi, 4
    jmp .expr_loop

.expr_ok:
    mov rax, 1
    ret

.expr_err:
    xor rax, rax
    ret

str_draw_rect db "draw_rect"
str_draw_text db "draw_text"
str_kmalloc   db "kmalloc"
str_write32   db "write32"
str_write64   db "write64"
str_read64    db "read64"

ext_table:
    dq str_draw_rect, 9, draw_rect
    dq str_draw_text, 9, draw_text
    dq str_kmalloc,   7, kmalloc
    dq str_write32,   7, uke_write32
    dq str_write64,   7, uke_write64
    dq str_read64,    6, uke_read64
    dq 0, 0, 0

str_pool_ptr dq str_pool
func_count   dq 0
main_addr    dq 0
sym_count    dq 0
stack_pos    dq 0