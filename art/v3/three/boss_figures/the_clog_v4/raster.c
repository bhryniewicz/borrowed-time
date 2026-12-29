// Rzut siatek na 3 bufory bez przeglądarki: ta sama matematyka co dawny shader w stage.js (strzępienie w układzie płata, rozdarcie, normalne włókien).
// raster <siatki.bin> <wyj. przedrostek> <px> – siatki.bin: nagłówek f32[8] (tear thin ph rip dis dim, liczba, 0), potem na część: i32 nv, ni; f32 mat part seed tear; pos3 rest3 n3 nr3 a4; i32 idx
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static float fr(float x) { return x - floorf(x); }
static float ss(float a, float b, float x) { x = (x - a) / (b - a); x = x < 0 ? 0 : x > 1 ? 1 : x; return x * x * (3 - 2 * x); }
static float hh(float x, float y) { x = fr(x * 123.34f); y = fr(y * 456.21f); float d = x * (x + 45.32f) + y * (y + 45.32f); x += d; y += d; return fr(x * y); }
static float vn(float x, float y) { float i = floorf(x), j = floorf(y), f = x - i, g = y - j; f = f * f * (3 - 2 * f); g = g * g * (3 - 2 * g);
  float a = hh(i, j), b = hh(i + 1, j), c = hh(i, j + 1), d = hh(i + 1, j + 1), p = a + (b - a) * f, q = c + (d - c) * f; return p + (q - p) * g; }
#define FN(x, y) (vn(x, y) + .45f * vn((x) * 2.3f + 4.f, (y) * 2.3f + 4.f))
int main(int c, char **v) {
  FILE *f = fopen(v[1], "rb"); int S = atoi(v[3]), W = 552 * S / 32, H = 400 * S / 32; float hd[8]; if (!f || fread(hd, 4, 8, f) != 8) return 1;
  float uT = hd[0], uTh = hd[1], uPh = hd[2], uR = hd[3], uD = hd[4], uDim = hd[5], *Z = malloc(W * H * 4), *O[3];
  for (int i = 0; i < W * H; i++) Z[i] = -1e9f;
  for (int k = 0; k < 3; k++) O[k] = calloc(W * H * 4, 4);
  for (int m = 0; m < (int)hd[6]; m++) {
    int n[2]; float B[4]; if (fread(n, 4, 2, f) != 2 || fread(B, 4, 4, f) != 4) return 2;
    float *D = malloc(n[0] * 64); int *I = malloc(n[1] * 4); if (fread(D, 64, n[0], f) != (size_t)n[0] || fread(I, 4, n[1], f) != (size_t)n[1]) return 3;
    float *X = malloc(n[0] * 8); for (int i = 0; i < n[0]; i++) X[i * 2] = (D[i * 16] + 242.f / 32) * S, X[i * 2 + 1] = (D[i * 16 + 1] + .5f) * S;
    for (int t = 0; t < n[1]; t += 3) { float *p[3], *s[3]; for (int k = 0; k < 3; k++) p[k] = D + I[t + k] * 16, s[k] = X + I[t + k] * 2;
      float ar = (s[1][0] - s[0][0]) * (s[2][1] - s[0][1]) - (s[1][1] - s[0][1]) * (s[2][0] - s[0][0]); if (fabsf(ar) < 1e-9f) continue;
      int x0 = ceilf(fminf(fminf(s[0][0], s[1][0]), s[2][0]) - .5f), x1 = floorf(fmaxf(fmaxf(s[0][0], s[1][0]), s[2][0]) - .5f), y0 = ceilf(fminf(fminf(s[0][1], s[1][1]), s[2][1]) - .5f), y1 = floorf(fmaxf(fmaxf(s[0][1], s[1][1]), s[2][1]) - .5f);
      if (x0 < 0) x0 = 0; if (y0 < 0) y0 = 0; if (x1 >= W) x1 = W - 1; if (y1 >= H) y1 = H - 1;
      for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) { float px = x + .5f, py = y + .5f;
        float w0 = ((s[1][0] - px) * (s[2][1] - py) - (s[1][1] - py) * (s[2][0] - px)) / ar, w1 = ((s[2][0] - px) * (s[0][1] - py) - (s[2][1] - py) * (s[0][0] - px)) / ar, w2 = 1 - w0 - w1; if (w0 < 0 || w1 < 0 || w2 < 0) continue;
        int o = y * W + x; float z = w0 * p[0][2] + w1 * p[1][2] + w2 * p[2][2]; if (z <= Z[o]) continue;
        float q[16]; for (int k = 0; k < 16; k++) q[k] = w0 * p[0][k] + w1 * p[1][k] + w2 * p[2][k];
        float *r = q + 3, *A = q + 12, u = A[0], vv = A[1], sA = A[2], qA = A[3], T = B[3] * uT, sg = vv > 0 ? 1.f : vv < 0 ? -1.f : 0.f;
        if (T > 0) { T *= 1 + uTh * sinf(u * 6.5f - uPh + B[2] * 1.7f) * ss(.1f, .6f, u); float sd = B[2] * 17.3f, g = ss(.12f, 1, u);
          float e = .55f * vn(sA * 1.5f + sd, sg * 7 + 3) + .45f * vn(sA * 4.6f + sd, sg * 9 + 5); if (fabsf(vv) > 1 - e * (.10f + .42f * g) * T) continue;
          float qq = qA + .22f * (vn(sA * 1.1f + sd, 3) - .5f) * g, k = .6f * vn(qq * 2.6f + sd, 1.5f) + .4f * vn(qq * 7.5f + sd, 8.5f); if (u > 1.02f - k * .62f * T) continue;
          if (u < .06f * T * vn(qA * 4 + sd, 2.5f)) continue; }
        if (B[3] != 0 && (uR > 0 || uD > 0)) { int cl = B[0] < 4.5f; float a = cl ? qA * 2.6f + B[2] * 7 : r[0] * 1.7f + 3, b = cl ? sA * .55f + 3 : r[1] * 1.1f + 3, a2 = cl ? qA * 7 + B[2] : r[0] * 5 + 7, b2 = cl ? sA * 1.3f : r[1] * 2.4f + 7, k = uD - r[1] / 11;
          if (k > 0 && .62f * vn(a, b) + .38f * vn(a2, b2) < k * 1.3f) continue;
          if (uR > 0 && .68f * vn(a + 11, b + 11) + .32f * vn(a2 + 5, b2 + 5) < uR * (B[0] == 5 ? .12f : B[0] > 4.5f ? .30f : .47f) * (r[1] > 7.6f ? .55f : 1)) continue; }
        float N[3], l1 = sqrtf(q[6] * q[6] + q[7] * q[7] + q[8] * q[8]) + 1e-9f, l2 = sqrtf(q[9] * q[9] + q[10] * q[10] + q[11] * q[11]) + 1e-9f;
        for (int k = 0; k < 3; k++) N[k] = B[0] < 4.5f ? q[6 + k] / l1 * .5f + q[9 + k] / l2 * .5f : q[6 + k];
        float l = sqrtf(N[0] * N[0] + N[1] * N[1] + N[2] * N[2]) + 1e-9f; if (N[2] < 0) l = -l; for (int k = 0; k < 3; k++) N[k] /= l;
        if (B[0] < 3.5f) { float a = qA * 2.6f + B[2] * 3, b = sA * .62f, e = .04f, a0 = FN(a, b), a1 = FN(a + e, b), a2 = FN(a, b + e); N[0] -= (a1 - a0) / e * .42f; N[1] += (a2 - a0) / e * .42f; l = sqrtf(N[0] * N[0] + N[1] * N[1] + N[2] * N[2]); for (int k = 0; k < 3; k++) N[k] /= l; }
        Z[o] = z; float *g = O[0] + o * 4; g[0] = N[0]; g[1] = N[1]; g[2] = N[2]; g[3] = B[0]; g = O[1] + o * 4; g[0] = r[0]; g[1] = r[1]; g[2] = z; g[3] = B[1]; g = O[2] + o * 4; g[0] = sA; g[1] = qA; g[2] = u; g[3] = uDim; } }
    free(D); free(I); free(X); }
  for (int k = 0; k < 3; k++) { char nm[4096]; snprintf(nm, 4096, "%s_%d.f32", v[2], k); FILE *g = fopen(nm, "wb"); fwrite(O[k], 16, W * H, g); fclose(g); }
  return 0; }
