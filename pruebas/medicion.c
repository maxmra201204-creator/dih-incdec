/* medicion.c - costo por operacion de INC, ADD, INC en memoria, LOCK INC y LOOP */
#include <stdio.h>
#include <stdint.h>
#include <time.h>

uint64_t ciclo_inc_reg(uint64_t n);
uint64_t ciclo_add_reg(uint64_t n);
void     ciclo_inc_mem(uint64_t *p, uint64_t n);
void     ciclo_lock_inc(uint64_t *p, uint64_t n);
uint64_t ciclo_loop(uint64_t n);

#define N 200000000ULL
static double ahora(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec / 1e9; }

int main(void) {
    volatile uint64_t memoria = 0;
    double m[5] = {1e9, 1e9, 1e9, 1e9, 1e9};
    uint64_t r = 0;
    for (int rep = 0; rep < 5; rep++) {
        double t;
        t = ahora(); r += ciclo_inc_reg(N);                     t = ahora() - t; if (t < m[0]) m[0] = t;
        t = ahora(); r += ciclo_add_reg(N);                     t = ahora() - t; if (t < m[1]) m[1] = t;
        t = ahora(); ciclo_inc_mem((uint64_t *)&memoria, N);   t = ahora() - t; if (t < m[2]) m[2] = t;
        t = ahora(); ciclo_lock_inc((uint64_t *)&memoria, N);  t = ahora() - t; if (t < m[3]) m[3] = t;
        t = ahora(); r += ciclo_loop(N);                        t = ahora() - t; if (t < m[4]) m[4] = t;
    }
    const char *nombre[] = {"inc rax  + dec/jnz", "add rax,1 + sub/jnz", "inc qword [mem]", "lock inc qword [mem]", "inc rax  + loop"};
    printf("%llu vueltas por prueba, mejor de 5 repeticiones\n", (unsigned long long)N);
    for (int i = 0; i < 5; i++)
        printf("%-22s %8.1f ms  %6.2f ns/vuelta\n", nombre[i], m[i] * 1000, m[i] * 1e9 / N);
    printf("comprobacion: %llu %llu\n", (unsigned long long)r, (unsigned long long)memoria);
    return 0;
}
