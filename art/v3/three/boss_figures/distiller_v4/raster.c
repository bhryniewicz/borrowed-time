// Raster brył (z-bufor) zamiast przeglądarki: gcc -O3 -march=native -o raster raster.c -lm;  ./raster <px> <plik bez .siatka> …
// <plik>.f32, 544×460, 13 liczb na piksel (wiersze od góry):  (normalna, materiał) | (spoczynkowe x, y, z bieżące, część) | (s, q, u, światło) | część albo 0.
// Strzępienie = wycinanie w układzie płata (u, v, s, q); kolor nadaje paint.py.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
typedef float f; static f T_, Th, Ph, Rp, Ds, Dm;
static inline f fr(f x) { return x - floorf(x); } static inline f mx(f a, f b, f t) { return a + (b - a) * t; }
static inline f h2(f x, f y) { x = fr(x * 123.34f); y = fr(y * 456.21f); f d = x * (x + 45.32f) + y * (y + 45.32f); x += d; y += d; return fr(x * y); }
static f vn(f x, f y) { f i = floorf(x), j = floorf(y), u = x - i, v = y - j; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v); return mx(mx(h2(i, j), h2(i + 1, j), u), mx(h2(i, j + 1), h2(i + 1, j + 1), u), v); }
static inline f ss(f a, f b, f x) { x = (x - a) / (b - a); x = x < 0 ? 0 : x > 1 ? 1 : x; return x * x * (3 - 2 * x); }
/** 1 = piksel wycięty; r – położenie spoczynkowe, A – (u, v, s, q), B – (materiał, część, ziarno, postrzępienie) */
static int cut(const f *r, const f *A, const f *B) {
  f u = A[0], v = A[1], s = A[2], q = A[3], T = B[3] * T_;
  if (T > 0) { T *= 1 + Th * sinf(u * 6.5f - Ph + B[2] * 1.7f) * ss(.1f, .6f, u); f sd = B[2] * 17.3f, g = ss(.12f, 1, u), sv = v > 0 ? 1 : v < 0 ? -1 : 0;
    f e = .55f * vn(s * 1.5f + sd, sv * 7 + 3) + .45f * vn(s * 4.6f + sd, sv * 9 + 5); if (fabsf(v) > 1 - e * (.10f + .42f * g) * T) return 1;       // nierówny brzeg
    f qq = q + .22f * (vn(s * 1.1f + sd, 3) - .5f) * g, k = .6f * vn(qq * 2.6f + sd, 1.5f) + .4f * vn(qq * 7.5f + sd, 8.5f); if (u > 1.02f - k * .62f * T) return 1; // języki na końcu
    f c = .68f * vn(qq * 1.9f + sd, s * .45f + sd) + .32f * vn(qq * 5 + sd, s * 1.2f); if (u < .10f * T * vn(q * 4 + sd, 2.5f)) return 1; if (c < .02f + .44f * ss(.3f, 1, u) * T - .08f * (1 - T)) return 1; } // szczeliny wzdłuż włókien
  if (B[0] == 13 && B[2] >= 0) { if (.6f * vn(s * 4.2f + B[1] * 3.1f, q * 4.2f + B[1] * 3.1f) + .4f * vn(s * 10 + B[1], q * 10 + B[1]) < .10f + B[2] * .95f) return 1; }   // kłąb pary rzednie dziurami, bez przezroczystości
  if (B[3] != 0 && B[0] != 6) { f k = Ds - r[1] / 30, a, b, c, d; if (B[0] < 4.5f) { a = q * 2.6f + B[2] * 7; b = s * .55f + 3; c = q * 7 + B[2]; d = s * 1.3f; } else { a = r[0] * 1.7f + 3; b = r[1] * 1.1f + 3; c = r[0] * 5 + 7; d = r[1] * 2.4f + 7; }
    if (k > 0 && .62f * vn(a, b) + .38f * vn(c, d) < k * 1.3f) return 1;                                                                               // śmierć: od dołu ku górze
    if (Rp > 0 && .68f * vn(a + 11, b + 11) + .32f * vn(c + 5, d + 5) < Rp * (B[0] > 4.5f ? .30f : .47f) * (r[1] > 8.4f ? .55f : 1)) return 1; }        // trafienie: rwie się wzdłuż włókien
  return 0; }
static void normals(const f *p, int n, const int *ix, int m, f *o) { memset(o, 0, n * 12); int t = ix && m ? m / 3 : n / 3;
  for (int k = 0; k < t; k++) { int a[3]; for (int j = 0; j < 3; j++) a[j] = m ? ix[k * 3 + j] : k * 3 + j; const f *A = p + a[0] * 3, *B = p + a[1] * 3, *C = p + a[2] * 3; f x = C[0] - B[0], y = C[1] - B[1], z = C[2] - B[2], X = A[0] - B[0], Y = A[1] - B[1], Z = A[2] - B[2], N[3] = {y * Z - z * Y, z * X - x * Z, x * Y - y * X}; for (int j = 0; j < 3; j++) for (int c = 0; c < 3; c++) o[a[j] * 3 + c] += N[c]; }
  for (int i = 0; i < n; i++) { f l = sqrtf(o[i * 3] * o[i * 3] + o[i * 3 + 1] * o[i * 3 + 1] + o[i * 3 + 2] * o[i * 3 + 2]); if (l < 1e-12f) l = 1; for (int c = 0; c < 3; c++) o[i * 3 + c] /= l; } }
int main(int n_, char **v_) { int S = atoi(v_[1]); const f X0 = -8.5f, Y0 = -36.f / 32; int W = 17 * S, H = (int)lroundf((424.f / 32 - Y0) * S); size_t N = (size_t)W * H;
  f *zb = malloc(N * 4), *o[3]; for (int k = 0; k < 3; k++) o[k] = malloc(N * 16);
  for (int a_ = 2; a_ < n_; a_++) { char nm[900]; snprintf(nm, 900, "%s.siatka", v_[a_]); FILE *fp = fopen(nm, "rb"); if (!fp) return 1; fseek(fp, 0, SEEK_END); long len = ftell(fp); rewind(fp); char *buf = malloc(len), *p = buf; if (fread(buf, 1, len, fp) != (size_t)len) return 1; fclose(fp);
    f *u = (f *)p; T_ = u[0]; Th = u[1]; Ph = u[2]; Rp = u[3]; Ds = u[4]; Dm = u[5]; int parts = *(int *)(p + 24); p += 28; for (size_t i = 0; i < N; i++) zb[i] = -1e9f; for (int k = 0; k < 3; k++) memset(o[k], 0, N * 16);
    for (int g = 0; g < parts; g++) { int n = ((int *)p)[0], m = ((int *)p)[1]; p += 8; f *P = (f *)p; p += n * 12; f *R = (f *)p; p += n * 12; f *A = (f *)p; p += n * 16; f *B = (f *)p; p += 16; int *ix = (int *)p; p += m * 4L;
      f *N1 = malloc(n * 12), *N2 = malloc(n * 12); normals(P, n, ix, m, N1); if (B[0] < 4.5f) { normals(R, n, ix, m, N2); for (int i = 0; i < n * 3; i++) N1[i] = N1[i] * .5f + N2[i] * .5f; }
      int t = m ? m / 3 : n / 3; for (int k = 0; k < t; k++) { int a[3]; f x[3], y[3]; for (int j = 0; j < 3; j++) { a[j] = m ? ix[k * 3 + j] : k * 3 + j; x[j] = (P[a[j] * 3] - X0) * S - .5f; y[j] = (P[a[j] * 3 + 1] - Y0) * S - .5f; }
        f D = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0]); if (fabsf(D) < 1e-9f) continue; int xa = (int)ceilf(fmaxf(0, fminf(x[0], fminf(x[1], x[2])))), xb = (int)floorf(fminf(W - 1, fmaxf(x[0], fmaxf(x[1], x[2])))), ya = (int)ceilf(fmaxf(0, fminf(y[0], fminf(y[1], y[2])))), yb = (int)floorf(fminf(H - 1, fmaxf(y[0], fmaxf(y[1], y[2]))));
        for (int j = ya; j <= yb; j++) for (int i = xa; i <= xb; i++) { f w1 = ((i - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (j - y[0])) / D, w2 = ((x[1] - x[0]) * (j - y[0]) - (i - x[0]) * (y[1] - y[0])) / D, w0 = 1 - w1 - w2; if (w0 < 0 || w1 < 0 || w2 < 0) continue;
          #define L(Q, s, c) (w0 * Q[a[0] * s + c] + w1 * Q[a[1] * s + c] + w2 * Q[a[2] * s + c])
          f z = L(P, 3, 2); size_t q = (size_t)j * W + i; if (z <= zb[q]) continue; f r[2] = {L(R, 3, 0), L(R, 3, 1)}, e[4] = {L(A, 4, 0), L(A, 4, 1), L(A, 4, 2), L(A, 4, 3)}; if (cut(r, e, B)) continue;
          f nx = L(N1, 3, 0), ny = L(N1, 3, 1), nz = L(N1, 3, 2), l = sqrtf(nx * nx + ny * ny + nz * nz) + 1e-9f; if (nz < 0) l = -l; zb[q] = z; f *c = o[0] + q * 4; c[0] = nx / l; c[1] = ny / l; c[2] = nz / l; c[3] = B[0]; c = o[1] + q * 4; c[0] = r[0]; c[1] = r[1]; c[2] = z; c[3] = B[1]; c = o[2] + q * 4; c[0] = e[2]; c[1] = e[3]; c[2] = e[0]; c[3] = Dm; } }
      free(N1); free(N2); }
    // piksel pliku = średnia próbek najliczniejszej w nim części (drobne części mają pierwszeństwo); pusty, gdy ciało zajmuje < 45%
    int K = S / 32, w = W / K, h = H / K, KK = K * K; f *O = malloc((size_t)w * h * 13 * 4); for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) { size_t id[256]; int pt[256], on = 0; f best = 0; int win = 0; for (int k = 0; k < KK; k++) { id[k] = (size_t)((h - y) * K - 1 - k / K) * W + x * K + k % K; pt[k] = (int)lroundf(o[1][id[k] * 4 + 3]); on += pt[k] > 0; }
      for (int k = 0; k < KK; k++) if (pt[k] > 0) { int c = 0, mt = (int)lroundf(o[0][id[k] * 4 + 3]); for (int j = 0; j < KK; j++) c += pt[j] == pt[k]; f v = c * (mt == 5 || mt == 6 || mt == 7 || mt == 8 || mt == 10 || mt >= 12 ? 1.35f : 1); if (v > best) { best = v; win = pt[k]; } }
      f *q = O + ((size_t)y * w + x) * 13; for (int c = 0; c < 12; c++) { f sm = 0; int m = 0; for (int k = 0; k < KK; k++) if (win && pt[k] == win) { sm += o[c / 4][id[k] * 4 + c % 4]; m++; } q[c] = m ? sm / m : 0; } q[12] = on >= KK * .45f ? win : 0; }
    free(buf); snprintf(nm, 900, "%s.f32", v_[a_]); fp = fopen(nm, "wb"); fwrite(O, 52, (size_t)w * h, fp); fclose(fp); free(O); snprintf(nm, 900, "%s.siatka", v_[a_]); remove(nm); }
  return 0; }
