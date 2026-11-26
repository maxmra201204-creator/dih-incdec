/* prueba_identidad.c - verifica identidad.asm contra referencias en C */
#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <pthread.h>

int  folio_siguiente(char *d, size_t n);
int  folio_anterior(char *d, size_t n);
int  intento_fallido(uint32_t *r);
void sesion_abrir_inseguro(uint64_t *a);
void sesion_cerrar_inseguro(uint64_t *a);
void sesion_abrir(uint64_t *a);
int  sesion_cerrar(uint64_t *a);

static int ok = 0, fallas = 0;
#define VERIFICA(d, c) do { if (c) ok++; else { fallas++; printf("FALLA: %s\n", d); } } while (0)

#define HILOS 4
#define VUELTAS 1000000
static uint64_t activas;
static void *abre_inseguro(void *x) { (void)x; for (int i = 0; i < VUELTAS; i++) sesion_abrir_inseguro(&activas); return NULL; }
static void *abre_atomico(void *x)  { (void)x; for (int i = 0; i < VUELTAS; i++) sesion_abrir(&activas); return NULL; }
static void *abre_y_cierra(void *x) { (void)x; for (int i = 0; i < VUELTAS; i++) { sesion_abrir(&activas); sesion_cerrar(&activas); } return NULL; }
static uint64_t corre(void *(*f)(void *)) {
    pthread_t h[HILOS]; activas = 0;
    for (int i = 0; i < HILOS; i++) pthread_create(&h[i], NULL, f, NULL);
    for (int i = 0; i < HILOS; i++) pthread_join(h[i], NULL);
    return activas;
}

int main(void) {
    /* 1) Folios: recorrido completo de 000000 a 999999 y vuelta */
    char folio[] = "DIH-000000", esperado[16];
    for (int v = 1; v <= 999999; v++) {
        int r = folio_siguiente(folio + 4, 6);
        snprintf(esperado, sizeof esperado, "DIH-%06d", v);
        VERIFICA("folio_siguiente", r == 0 && strcmp(folio, esperado) == 0);
    }
    VERIFICA("desborde al sumar", folio_siguiente(folio + 4, 6) == 1 && strcmp(folio, "DIH-000000") == 0);
    VERIFICA("desborde al restar", folio_anterior(folio + 4, 6) == 1 && strcmp(folio, "DIH-999999") == 0);
    for (int v = 999998; v >= 0; v--) {
        int r = folio_anterior(folio + 4, 6);
        snprintf(esperado, sizeof esperado, "DIH-%06d", v);
        VERIFICA("folio_anterior", r == 0 && strcmp(folio, esperado) == 0);
    }
    char ej[] = "DIH-000999"; folio_siguiente(ej + 4, 6);
    printf("folio_siguiente(\"DIH-000999\") -> \"%s\"\n", ej);
    char ej2[] = "DIH-010000"; folio_anterior(ej2 + 4, 6);
    printf("folio_anterior (\"DIH-010000\") -> \"%s\"\n", ej2);
    char ej3[] = "DIH-999999"; int d = folio_siguiente(ej3 + 4, 6);
    printf("folio_siguiente(\"DIH-999999\") -> \"%s\" (desborde=%d)\n", ej3, d);

    /* 2) Intentos de acceso */
    uint32_t restantes = 3; int r1 = intento_fallido(&restantes), r2 = intento_fallido(&restantes),
             r3 = intento_fallido(&restantes), r4 = intento_fallido(&restantes);
    printf("intentos: %d %d %d %d (restantes=%u)\n", r1, r2, r3, r4, restantes);
    VERIFICA("intentos", r1 == 0 && r2 == 0 && r3 == 1 && r4 == 1 && restantes == 0);

    /* 3) Sesiones con varios hilos */
    uint64_t esperado_total = (uint64_t)HILOS * VUELTAS;
    for (int k = 0; k < 3; k++) {
        uint64_t sin = corre(abre_inseguro), con = corre(abre_atomico), par = corre(abre_y_cierra);
        printf("sesiones (%d hilos x %d): sin LOCK=%llu (perdidas %llu)  con LOCK=%llu  abrir+cerrar=%llu\n",
               HILOS, VUELTAS, (unsigned long long)sin, (unsigned long long)(esperado_total - sin),
               (unsigned long long)con, (unsigned long long)par);
        VERIFICA("lock inc exacto", con == esperado_total);
        VERIFICA("abrir+cerrar vuelve a 0", par == 0);
    }
    uint64_t a = 1; VERIFICA("sesion_cerrar ultima", sesion_cerrar(&a) == 1 && a == 0);
    a = 2;          VERIFICA("sesion_cerrar no ultima", sesion_cerrar(&a) == 0 && a == 1);

    printf("\n%d verificaciones correctas, %d fallas\n", ok, fallas);
    return fallas != 0;
}
