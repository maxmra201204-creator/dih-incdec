# Incremento y decremento en ensamblador — Digital Identity Hub

Ejemplos en NASM (Linux x86-64) de las instrucciones `INC`, `DEC` y `LOCK INC` / `LOCK DEC`,
aplicadas a funciones de la plataforma Digital Identity Hub.

## Contenido

| Archivo | Qué es |
| --- | --- |
| `src/registros.asm` | INC y DEC en registros de 8, 16, 32 y 64 bits y en memoria; muestra el valor y las banderas CF, ZF, SF y OF |
| `src/identidad.asm` | `folio_siguiente`, `folio_anterior` (folios con acarreo decimal), `intento_fallido` (bloqueo de cuenta) y `sesion_abrir` / `sesion_cerrar` (contador atómico) |
| `src/medicion.asm` | Ciclos para medir INC, ADD, INC en memoria, LOCK INC y LOOP |
| `pruebas/prueba_identidad.c` | 2,000,009 verificaciones de `identidad.asm` contra C, incluida la prueba con 4 hilos |
| `pruebas/medicion.c`, `pruebas/contencion.c` | Mediciones de rendimiento |
| `datos/salida_esperada_registros.txt` | Salida exacta esperada de `registros` |

## Uso local (Ubuntu 24.04 o similar)

```bash
sudo apt-get install nasm binutils gcc make
make test     # pruebas funcionales
make medir    # mediciones de rendimiento
./registros
```

## Uso con Docker

```bash
docker build -t dih/incdec .                    # ensambla, liga y ejecuta make test
docker run --rm dih/incdec                      # demostración de registros y banderas
docker run --rm dih/incdec ./prueba_identidad   # pruebas de folios, intentos y sesiones
docker run --rm dih/incdec ./medicion           # medición de rendimiento
# En equipos ARM (Apple Silicon):
docker build --platform linux/amd64 -t dih/incdec .
```
