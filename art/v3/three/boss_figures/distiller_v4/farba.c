// Dwie najcięższe funkcje paint.py (szum i plamy pędzla): gcc -O3 -march=native -shared -fPIC -o farba.so farba.c -lm
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
typedef float f; static inline int64_t w(int64_t a) { return a & 511; }
static inline f v1(const f *G, f x, f y, f s) { x += s * 37.7f + 100; y += s * 17.3f + 100; f a = floorf(x), b = floorf(y), p = x - a, q = y - b; int64_t i = a, j = b; p = p * p * (3 - 2 * p); q = q * q * (3 - 2 * q);
  #define A(c, d) G[w(j + d) * 512 + w(i + c)]
  return (A(0, 0) * (1 - p) + A(1, 0) * p) * (1 - q) + (A(0, 1) * (1 - p) + A(1, 1) * p) * q; }
void vn(const f *G, const f *x, const f *y, f s, int64_t n, f *o) { for (int64_t k = 0; k < n; k++) o[k] = v1(G, x[k], y[k], s); }
typedef struct { int64_t key; int32_t at; } E; static int cmp(const void *a, const void *b) { int64_t p = ((E *)a)->key, q = ((E *)b)->key; return p < q ? -1 : p > q; }
void dabs(const f *G, const f *t, const f *X, const f *Y, const int64_t *part, const uint8_t *ok, f size, int s, int64_t n, f *o) { E *e = malloc(n * sizeof(E)); int64_t m = 0;
  for (int64_t k = 0; k < n; k++) { o[k] = 0; if (!ok[k]) continue; f c = 3.1f / size, x = X[k] + (v1(G, X[k] * c, Y[k] * c, s) - .5f) * size * .9f, y = Y[k] + (v1(G, x * c, Y[k] * c, s + 1) - .5f) * size * .9f; x /= size; y /= size; int64_t ci = floorf(x), cj = floorf(y), who = 0; f best = 1e9f;
    for (int a = -1; a < 2; a++) for (int b = -1; b < 2; b++) { int64_t i = ci + a, j = cj + b; f p = x - i - G[w(j + s) * 512 + w(i)], q = y - j - G[w(i + 91 + s) * 512 + w(j)], d = p * p + q * q; if (d < best) { best = d; who = (i + 5000) * 100000 + j + 5000; } }
    e[m].key = who * 1024 + part[k]; e[m++].at = k; }
  qsort(e, m, sizeof(E), cmp); for (int64_t a = 0; a < m;) { int64_t b = a; double z = 0; while (b < m && e[b].key == e[a].key) z += t[e[b++].at]; z /= b - a; for (; a < b; a++) o[e[a].at] = z; } free(e); }
