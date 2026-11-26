; ============================================================================
; identidad.asm - Rutinas de incremento y decremento para Digital Identity Hub
; Linux x86-64, NASM. Interfaz C (ABI System V AMD64): rdi, rsi -> rax.
;
;   int      folio_siguiente(char *digitos, size_t n);   // +1 decimal con acarreo
;   int      folio_anterior (char *digitos, size_t n);   // -1 decimal con prestamo
;   int      intento_fallido(uint32_t *restantes);       // 1 = cuenta bloqueada
;   void     sesion_abrir_inseguro(uint64_t *activas);   // inc sin lock
;   void     sesion_cerrar_inseguro(uint64_t *activas);  // dec sin lock
;   void     sesion_abrir(uint64_t *activas);            // lock inc
;   int      sesion_cerrar(uint64_t *activas);           // lock dec; 1 = ya no hay
; ============================================================================
section .text
    global folio_siguiente, folio_anterior, intento_fallido
    global sesion_abrir_inseguro, sesion_cerrar_inseguro
    global sesion_abrir, sesion_cerrar

; ----------------------------------------------------------------------------
; folio_siguiente: suma 1 a una cadena de digitos ASCII, de derecha a izquierda.
;   rdi = primer digito, rsi = cantidad de digitos.
;   Regresa 0 si todo bien; 1 si hubo desborde (999999 -> 000000).
; ----------------------------------------------------------------------------
folio_siguiente:
    xor     eax, eax
    test    rsi, rsi
    jz      .desborde               ; sin digitos: no hay a donde sumar
    lea     rdx, [rdi + rsi - 1]    ; rdx = ultimo digito
.digito:
    inc     byte [rdx]              ; '0'..'8' -> '1'..'9'; '9' -> ':'
    cmp     byte [rdx], '9'
    jbe     .listo                  ; no hubo acarreo: terminar
    mov     byte [rdx], '0'         ; '9' + 1 -> '0' y llevar 1
    dec     rdx                     ; digito de la izquierda
    dec     rsi                     ; quedan menos digitos
    jnz     .digito
.desborde:
    mov     eax, 1
.listo:
    ret

; ----------------------------------------------------------------------------
; folio_anterior: resta 1 a una cadena de digitos ASCII (con prestamo).
;   Regresa 0 si todo bien; 1 si hubo desborde (000000 -> 999999).
; ----------------------------------------------------------------------------
folio_anterior:
    xor     eax, eax
    test    rsi, rsi
    jz      .desborde
    lea     rdx, [rdi + rsi - 1]
.digito:
    dec     byte [rdx]              ; '1'..'9' -> '0'..'8'; '0' -> '/'
    cmp     byte [rdx], '0'
    jae     .listo                  ; no hubo prestamo
    mov     byte [rdx], '9'         ; '0' - 1 -> '9' y pedir prestado
    dec     rdx
    dec     rsi
    jnz     .digito
.desborde:
    mov     eax, 1
.listo:
    ret

; ----------------------------------------------------------------------------
; intento_fallido: descuenta un intento de acceso.
;   rdi = direccion del contador de intentos restantes.
;   Regresa 1 si la cuenta queda (o ya estaba) bloqueada, 0 si aun hay intentos.
; ----------------------------------------------------------------------------
intento_fallido:
    mov     eax, 1
    cmp     dword [rdi], 0
    je      .fin                    ; ya bloqueada: no bajar de 0
    dec     dword [rdi]             ; DEC actualiza ZF con el nuevo valor
    setz    al                      ; al = 1 si llego a 0
.fin:
    ret

; ----------------------------------------------------------------------------
; Contador de sesiones activas SIN proteccion (para comparar).
; Con varios hilos, dos INC simultaneos pueden leer el mismo valor y una
; de las sumas se pierde.
; ----------------------------------------------------------------------------
sesion_abrir_inseguro:
    inc     qword [rdi]
    ret

sesion_cerrar_inseguro:
    dec     qword [rdi]
    ret

; ----------------------------------------------------------------------------
; Contador de sesiones activas ATOMICO: el prefijo LOCK hace que la lectura,
; la suma y la escritura ocurran como una sola operacion indivisible.
; ----------------------------------------------------------------------------
sesion_abrir:
    lock inc qword [rdi]
    ret

sesion_cerrar:
    xor     eax, eax
    lock dec qword [rdi]
    setz    al                      ; 1 si se cerro la ultima sesion
    ret

section .note.GNU-stack noalloc noexec nowrite progbits
