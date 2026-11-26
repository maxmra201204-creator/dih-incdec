; medicion.asm - ciclos de n vueltas para medir el costo de cada forma de incrementar
section .text
    global ciclo_inc_reg, ciclo_add_reg, ciclo_inc_mem, ciclo_lock_inc, ciclo_loop

; uint64 ciclo_inc_reg(uint64 n): rax += 1 con INC, n veces
ciclo_inc_reg:
    xor     eax, eax
.c: inc     rax
    dec     rdi
    jnz     .c
    ret

; uint64 ciclo_add_reg(uint64 n): rax += 1 con ADD, n veces
ciclo_add_reg:
    xor     eax, eax
.c: add     rax, 1
    sub     rdi, 1
    jnz     .c
    ret

; void ciclo_inc_mem(uint64 *p, uint64 n): INC sobre memoria
ciclo_inc_mem:
.c: inc     qword [rdi]
    dec     rsi
    jnz     .c
    ret

; void ciclo_lock_inc(uint64 *p, uint64 n): LOCK INC sobre memoria
ciclo_lock_inc:
.c: lock inc qword [rdi]
    dec     rsi
    jnz     .c
    ret

; uint64 ciclo_loop(uint64 n): mismo conteo usando LOOP en lugar de DEC + JNZ
ciclo_loop:
    xor     eax, eax
    mov     rcx, rdi
.c: inc     rax
    loop    .c
    ret

section .note.GNU-stack noalloc noexec nowrite progbits
