; ============================================================================
; registros.asm - Demostracion de INC y DEC en registros especificos y en
; memoria, con el estado de las banderas despues de cada operacion.
; Linux x86-64, NASM + GNU ld, sin libc.
; ============================================================================
%define SYS_WRITE 1
%define SYS_EXIT  60

; muestra "texto", registro  -> imprime el texto, el valor en hexadecimal
; del registro de 64 bits indicado y las banderas CF ZF SF OF
%macro muestra 2
    pushfq                          ; guarda banderas (antes de tocar nada)
    push    %2                      ; guarda el valor a mostrar
    lea     rsi, [rel %1]
    mov     edx, %1_len
    call    imprime
    pop     rax                     ; valor
    pop     rbx                     ; banderas
    call    imprime_estado
%endmacro

section .rodata
t01: db "inc al   (0x7F -> 0x80)         rax="
t01_len equ $ - t01
t02: db "inc al   (0xFF -> 0x00)         rax="
t02_len equ $ - t02
t03: db "dec bl   (0x00 -> 0xFF)         rbx="
t03_len equ $ - t03
t04: db "dec cx   (0x0001 -> 0x0000)     rcx="
t04_len equ $ - t04
t05: db "inc edx  (limpia bits 32-63)    rdx="
t05_len equ $ - t05
t06: db "inc dx   (respeta bits 16-63)   rdx="
t06_len equ $ - t06
t07: db "dec rsi  (0 -> -1, 64 bits)     rsi="
t07_len equ $ - t07
t08: db "inc r8   (0x7FFF...F -> min)    r8 ="
t08_len equ $ - t08
t09: db "stc; inc r9 (CF no cambia)      r9 ="
t09_len equ $ - t09
t10: db "add r9,1 (CF si cambia)         r9 ="
t10_len equ $ - t10
t11: db "inc byte [mem] (0xFE -> 0xFF)   mem="
t11_len equ $ - t11
t12: db "dec qword [mem] (5 -> 4)        mem="
t12_len equ $ - t12
t_cf: db " CF="                     ; las 4 etiquetas miden 4 bytes
t_zf: db " ZF="
t_sf: db " SF="
t_of: db " OF="

section .data
byte_mem:   db 0xFE
qword_mem:  dq 5

section .bss
hex:        resb 19                 ; "0x" + 16 digitos + salto

section .text
    global _start
_start:
    ; ---- Registros de 8 bits ----------------------------------------------
    mov     eax, 0x7F
    inc     al                      ; 0x7F + 1: desbordamiento con signo
    muestra t01, rax
    mov     eax, 0xFF
    inc     al                      ; 0xFF + 1 = 0x00 (vuelta), ZF = 1
    muestra t02, rax
    xor     ebx, ebx
    dec     bl                      ; 0x00 - 1 = 0xFF, SF = 1
    muestra t03, rbx

    ; ---- Registros de 16, 32 y 64 bits -------------------------------------
    mov     rcx, 0x1111111111110001
    dec     cx                      ; solo cambian los 16 bits bajos
    muestra t04, rcx
    mov     rdx, 0xAAAAAAAA00000041
    inc     edx                     ; escribir 32 bits pone en 0 los 32 altos
    muestra t05, rdx
    mov     rdx, 0xAAAAAAAA00000041
    inc     dx                      ; escribir 16 bits conserva el resto
    muestra t06, rdx
    xor     esi, esi
    dec     rsi                     ; 0 - 1 = 0xFFFF...FF (-1)
    muestra t07, rsi
    mov     r8, 0x7FFFFFFFFFFFFFFF
    inc     r8                      ; maximo positivo + 1 = minimo negativo
    muestra t08, r8

    ; ---- INC/DEC no modifican CF; ADD/SUB si ------------------------------
    mov     r9, -1
    stc                             ; CF = 1 a proposito
    inc     r9                      ; -1 + 1 = 0: CF sigue en 1
    muestra t09, r9
    clc                             ; CF = 0 a proposito
    mov     r9, -1
    add     r9, 1                   ; -1 + 1 = 0 con acarreo: ADD pone CF = 1
    muestra t10, r9

    ; ---- Operandos en memoria ---------------------------------------------
    inc     byte [rel byte_mem]
    movzx   r10, byte [rel byte_mem]
    muestra t11, r10
    dec     qword [rel qword_mem]
    mov     r11, [rel qword_mem]
    muestra t12, r11

    mov     eax, SYS_EXIT
    xor     edi, edi
    syscall

; ----------------------------------------------------------------------------
; imprime: write(1, rsi, rdx)
; ----------------------------------------------------------------------------
imprime:
    mov     eax, SYS_WRITE
    mov     edi, 1
    syscall
    ret

; ----------------------------------------------------------------------------
; imprime_estado: rax = valor, rbx = banderas. Escribe el valor en hex y
; " CF=x ZF=x SF=x OF=x". Bits de RFLAGS: CF=0, ZF=6, SF=7, OF=11.
; ----------------------------------------------------------------------------
imprime_estado:
    ; valor hexadecimal de 16 digitos
    lea     rdi, [rel hex]
    mov     word [rdi], '0x'
    mov     ecx, 16
.digito:
    rol     rax, 4                  ; trae el nibble alto a la parte baja
    mov     edx, eax
    and     edx, 0xF
    cmp     edx, 9
    jbe     .num
    add     edx, 'A' - '0' - 10
.num:
    add     edx, '0'
    mov     r8d, 18
    sub     r8d, ecx                ; posicion = 2 + (16 - restantes)
    mov     [rdi + r8], dl
    dec     ecx                     ; DEC como contador del ciclo
    jnz     .digito
    lea     rsi, [rel hex]
    mov     edx, 18
    call    imprime
    ; banderas
    mov     r12, rbx
    lea     rsi, [rel t_cf]
    mov     ecx, 0
    call    bandera
    lea     rsi, [rel t_zf]
    mov     ecx, 6
    call    bandera
    lea     rsi, [rel t_sf]
    mov     ecx, 7
    call    bandera
    lea     rsi, [rel t_of]
    mov     ecx, 11
    call    bandera
    mov     byte [rel hex], 10
    lea     rsi, [rel hex]
    mov     edx, 1
    call    imprime
    ret

; bandera: rsi = etiqueta de 4 bytes, ecx = numero de bit, r12 = banderas.
; Escribe la etiqueta y '0' o '1'.
bandera:
    push    rcx
    mov     edx, 4
    call    imprime                 ; syscall altera rcx: por eso se guardo
    pop     rcx
    mov     rax, r12
    shr     rax, cl                 ; lleva el bit pedido a la posicion 0
    and     eax, 1
    add     al, '0'
    mov     [rel hex], al
    lea     rsi, [rel hex]
    mov     edx, 1
    call    imprime
    ret

section .note.GNU-stack noalloc noexec nowrite progbits
