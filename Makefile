# Makefile - Instrucciones de incremento y decremento (Digital Identity Hub)
ASFLAGS = -f elf64 -g -F dwarf
CFLAGS  = -O2 -Wall -pthread

all: registros prueba_identidad medicion contencion

%.o: src/%.asm
	nasm $(ASFLAGS) $< -o $@ -l $*.lst

registros: registros.o
	ld -z noexecstack $< -o $@

prueba_identidad: pruebas/prueba_identidad.c identidad.o
	gcc $(CFLAGS) $^ -o $@

medicion: pruebas/medicion.c medicion.o
	gcc $(CFLAGS) $^ -o $@

contencion: pruebas/contencion.c identidad.o
	gcc $(CFLAGS) $^ -o $@

# Pruebas funcionales: salida exacta de registros y 2,000,009 verificaciones de identidad.asm
test: registros prueba_identidad
	./registros > salida_registros.txt
	diff -u datos/salida_esperada_registros.txt salida_registros.txt
	./prueba_identidad

# Mediciones de rendimiento (los tiempos dependen del procesador)
medir: medicion contencion
	./medicion
	./contencion

clean:
	rm -f *.o *.lst registros prueba_identidad medicion contencion salida_registros.txt

.PHONY: all test medir clean
