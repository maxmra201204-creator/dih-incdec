/* contencion.c - costo de LOCK INC con 1, 2 y 4 hilos sobre el mismo contador */
#include <stdio.h>
#include <stdint.h>
#include <pthread.h>
#include <time.h>
void sesion_abrir(uint64_t *a);
#define TOTAL 8000000
static uint64_t c; static int por_hilo;
static void *f(void *x) { (void)x; for (int i = 0; i < por_hilo; i++) sesion_abrir(&c); return NULL; }
static double ahora(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec / 1e9; }
int main(void) {
    int hilos[] = {1, 2, 4};
    printf("%d operaciones LOCK INC repartidas entre los hilos, mejor de 5\n", TOTAL);
    for (int k = 0; k < 3; k++) {
        double m = 1e9;
        for (int r = 0; r < 5; r++) {
            pthread_t h[4]; c = 0; por_hilo = TOTAL / hilos[k];
            double t = ahora();
            for (int i = 0; i < hilos[k]; i++) pthread_create(&h[i], NULL, f, NULL);
            for (int i = 0; i < hilos[k]; i++) pthread_join(h[i], NULL);
            t = ahora() - t; if (t < m) m = t;
        }
        printf("%d hilo(s): %7.1f ms  %6.2f ns/operacion  (contador=%llu)\n", hilos[k], m * 1000, m * 1e9 / TOTAL, (unsigned long long)c);
    }
    return 0;
}
