# Draws the profile page (../assets/*.svg) and writes ../README.md. Run: powershell -ExecutionPolicy Bypass -File tools\build-art.ps1
$ErrorActionPreference = 'Stop'
$out = Join-Path $PSScriptRoot '..\assets'
New-Item -ItemType Directory -Force $out | Out-Null

Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Text;
public class Px {
  public int W, H; public string[,] C;
  public Px(int w, int h) { W = w; H = h; C = new string[w, h]; }
  public void Set(int x, int y, string c) { if (x >= 0 && y >= 0 && x < W && y < H) C[x, y] = c; }
  public void Rect(int x, int y, int w, int h, string c) { for (int j = y; j < y + h; j++) for (int i = x; i < x + w; i++) Set(i, j, c); }
  public void Frame(int x, int y, int w, int h, string c) { Rect(x, y, w, 1, c); Rect(x, y + h - 1, w, 1, c); Rect(x, y, 1, h, c); Rect(x + w - 1, y, 1, h, c); }
  public void Disc(double cx, double cy, double rx, double ry, string c) {
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) {
      double a = (x - cx) / rx, b = (y - cy) / ry; if (a * a + b * b <= 1) C[x, y] = c; } }
  public void Line(int x0, int y0, int x1, int y1, int t, string c) {
    int n = Math.Max(Math.Abs(x1 - x0), Math.Abs(y1 - y0)); if (n == 0) n = 1;
    for (int i = 0; i <= n; i++) Rect((int)Math.Round(x0 + (x1 - x0) * i / (double)n) - t / 2, (int)Math.Round(y0 + (y1 - y0) * i / (double)n) - t / 2, t, t, c); }
  public void Poly(int[] p, string c) {
    int n = p.Length / 2;
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) {
      bool s = false; double X = x + .01, Y = y + .01;
      for (int i = 0, j = n - 1; i < n; j = i++) {
        double xi = p[2 * i], yi = p[2 * i + 1], xj = p[2 * j], yj = p[2 * j + 1];
        if ((yi > Y) != (yj > Y) && X < (xj - xi) * (Y - yi) / (yj - yi) + xi) s = !s; }
      if (s) C[x, y] = c; } }
  public void Outline(string c) {
    string[,] o = (string[,])C.Clone();
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) if (o[x, y] == null) {
      if ((x > 0 && o[x - 1, y] != null) || (x < W - 1 && o[x + 1, y] != null) || (y > 0 && o[x, y - 1] != null) || (y < H - 1 && o[x, y + 1] != null)) C[x, y] = c; } }
  public void Grid(int ox, int oy, string[] rows, string pal, bool mirror) {
    Dictionary<char, string> d = new Dictionary<char, string>();
    foreach (string kv in pal.Split(' ')) d[kv[0]] = kv.Substring(2);
    for (int y = 0; y < rows.Length; y++) for (int x = 0; x < rows[y].Length; x++) {
      string c; if (!d.TryGetValue(rows[y][x], out c)) continue;
      Set(ox + x, oy + y, c); if (mirror) Set(ox + 2 * rows[y].Length - 1 - x, oy + y, c); } }
  static string F = "A0E11111F111111 B1E11111E11111E C0E11101010110E D1E11111111111E E1F10101E10101F F1F10101E101010 G0E11101711110F H1111111F111111 I0E04040404040E J0702020202120C K11121418141211 L1010101010101F M111B1515111111 N11191513111111 O0E11111111110E P1E11111E101010 Q0E11111115120D R1E11111E141211 S0F10100E01011E T1F040404040404 U1111111111110E V11111111110A04 W11111115151B11 X11110A040A1111 Y11110A04040404 Z1F01020408101F @0E11171517100E .00000000000C0C -0000001F000000 /01010204081010 +0004041F040400 !04040404040004 1040C040404040E 20E11010204081F 31F02040201110E";
  public static int TextW(string s, int k) { return s.Length * 6 * k - k; }
  public void Text(int x, int y, string s, int k, string c, string shade) {
    foreach (char ch in s) {
      if (ch != ' ') foreach (string g in F.Split(' ')) if (g[0] == ch)
        for (int r = 0; r < 7; r++) { int bits = Convert.ToInt32(g.Substring(1 + 2 * r, 2), 16);
          for (int b = 0; b < 5; b++) if ((bits >> (4 - b) & 1) == 1) {
            if (shade != null) Rect(x + b * k + 1, y + r * k + 1, k, k, shade); }
        }
      x += 6 * k; }
    x -= s.Length * 6 * k;
    foreach (char ch in s) {
      if (ch != ' ') foreach (string g in F.Split(' ')) if (g[0] == ch)
        for (int r = 0; r < 7; r++) { int bits = Convert.ToInt32(g.Substring(1 + 2 * r, 2), 16);
          for (int b = 0; b < 5; b++) if ((bits >> (4 - b) & 1) == 1) Rect(x + b * k, y + r * k, k, k, c); }
      x += 6 * k; } }
  // ---- shading helpers ----
  static double[] B4 = { 0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5 };
  static double By(int x, int y) { return (B4[(y & 3) * 4 + (x & 3)] + .5) / 16; }
  static double Rnd(int a, int b) { uint h = unchecked((uint)(a * 374761393 + b * 668265263)); h = unchecked((h ^ (h >> 13)) * 1274126177u); return ((h ^ (h >> 16)) & 0xffff) / 65535.0; }
  static double Tri(double t) { t -= Math.Floor(t); return Math.Abs(t * 2 - 1); }
  static string Al(string rgb, double a) { int v = (int)Math.Round(a * 255); if (v < 0) v = 0; if (v > 255) v = 255; return rgb + v.ToString("x2"); }
  static string Mix(string[] c, double f, int x, int y) {
    if (f < 0) f = 0; int i = (int)f; double r = (f - i - .3) / .4; if (r > By(x, y)) i++; return c[Math.Min(c.Length - 1, i)]; }
  public void Grad(int x, int y, int w, int h, string[] c) { for (int j = 0; j < h; j++) for (int i = 0; i < w; i++) Set(x + i, y + j, Mix(c, j * (c.Length - 1) / Math.Max(1.0, h - 1), x + i, y + j)); }
  public void Ell(double cx, double cy, double rx, double ry, string c) { for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { double a = (x + .5 - cx) / rx, b = (y + .5 - cy) / ry; if (a * a + b * b <= 1) C[x, y] = c; } }
  public void Glow(double cx, double cy, double rx, double ry, string rgb, double max, int steps) {
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { double a = (x + .5 - cx) / rx, b = (y + .5 - cy) / ry, d = Math.Sqrt(a * a + b * b); if (d >= 1) continue;
      double q = Math.Ceiling((1 - d) * steps) / steps; C[x, y] = Al(rgb, max * q * q); } }
  public void Blit(Px s, int ox, int oy) { for (int y = 0; y < s.H; y++) for (int x = 0; x < s.W; x++) if (s.C[x, y] != null) Set(ox + x, oy + y, s.C[x, y]); }
  public void Tint(string[] c, int y0, int y1) { for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) if (C[x, y] != null) C[x, y] = c[Math.Max(0, Math.Min(c.Length - 1, (y - y0) * c.Length / (y1 - y0 + 1)))]; }
  public void Moon(double cx, double cy, double r) {
    string[] c = { "#fbfff4", "#e6f7ec", "#c5e9e2", "#9ed3d6" }; double[,] cr = { { -.35, -.3, .2 }, { .3, -.42, .13 }, { .12, .2, .24 }, { -.45, .3, .13 }, { .5, .12, .1 }, { -.05, -.05, .08 } };
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { double a = (x + .5 - cx) / r, b = (y + .5 - cy) / r, d = a * a + b * b; if (d > 1) continue;
      double l = 1.1 - a * .9 + b * .9; int k = 0;
      for (int i = 0; i < cr.GetLength(0); i++) { double p = a - cr[i, 0], q = b - cr[i, 1], e = Math.Sqrt(p * p + q * q) / cr[i, 2]; if (e < 1) k = 1; else if (e < 1.25 && p - q > 0) k = -1; }
      C[x, y] = c[Math.Max(0, Math.Min(3, (int)(l - By(x, y) * .3 + .1) + k))]; } }
  public void Aurora(int y0, double max) {
    for (int x = 0; x < W; x++) { double yb = y0 + 6 * Math.Sin(x / 33.0) + 3 * Math.Sin(x / 14.0 + 1), len = 24 + 9 * Tri(x / 73.0) + 5 * Rnd(x / 2, 3), ray = .74 + .16 * Math.Sin(x / 4.0 + 2 * Math.Sin(x / 17.0)) + .1 * Math.Sin(x / 23.0);
      double side = Math.Min(1, Math.Min(x, W - x) / 40.0 + .25);
      for (int y = (int)(yb - len); y < yb + 4; y++) { double t = (yb - y) / len, a = t < 0 ? 1 + t * len / 4 : Math.Pow(1 - t, 1.3); a = Math.Round(a * ray * side * 6) / 6; if (a <= 0) continue;
        Set(x, y, Al(t < .35 ? "#58f0c4" : t < .65 ? "#4cb4e0" : "#8a78e8", max * a)); } } }
  // c = snow lit, snow shade, rock lit, rock shade
  public void Mountain(int px, int py, double sl, int by, int sd, string[] c) {
    for (int y = py; y < by; y++) { int d = y - py; int L = (int)(d * sl + 2 * Rnd(y / 2, px)), R = (int)(d * sl * .95 + 2 * Rnd(y / 2, px + 9)); double rg = px + 2.2 * Math.Sin(d / 3.1 + px) - d * .22;
      for (int x = px - L; x <= px + R; x++) { bool lit = x >= rg; double e = Math.Abs(x - rg); bool sn = d < sd + 6 * Tri(x / 9.0 + .2) - e * .12 || (lit && d < sd + 14 && Tri((x - d * .8) / 11.0) > .86);
        bool crease = !sn && Tri((x + (lit ? -d : d) * .7) / 15.0) > .84; Set(x, y, sn ? (lit ? c[0] : c[1]) : (lit ^ crease ? c[2] : c[3])); } } }
  public void Hill(double b, double a1, double p1, double a2, double p2, double ph, double step, string[] c) {
    for (int x = 0; x < W; x++) { int t = (int)Math.Round(b + a1 * Math.Sin(x / p1 + ph) + a2 * Math.Sin(x / p2 + ph * 2)); for (int y = t; y < H; y++) Set(x, y, y == t ? c[0] : Mix(c, 1 + (y - t) / step, x, y)); } }
  // c = snow lit, snow shade, leaf lit, leaf mid, leaf dark
  public void Pine(int cx, int top, int h, string[] c) {
    int n = Math.Max(2, h / 7), th = h / n; Rect(cx - 1, top + n * th, 2, 3, "#3b2c2b");
    for (int k = 0; k < n; k++) for (int r = 0; r <= th; r++) { double hw = .6 + k * 1.15 + r * (.62 + k * .07); int y = top + k * th + r;
      for (int x = (int)Math.Floor(cx - hw); x < cx + hw; x++) { double q = (x + .5 - cx) / hw; bool tip = r == th && ((x + k) & 1) == 0; if (tip) continue;
        bool sn = r < 1 + th * .55 * Tri(x / 5.0 + k * .3) * (q > -.2 ? 1.1 : .75) && Math.Abs(q) > (k == 0 ? -1 : .28);
        Set(x, y, sn ? (q > 0 ? c[0] : c[1]) : q > .35 ? c[2] : q > -.35 ? c[3] : c[4]); } } }
  public void Inset(int m) { for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) if (x < m || y < m || x >= W - m || y >= H - m) C[x, y] = null; }
  void Sym(int cx, int off, int y, int w, int h, string c) { Rect(cx - off - w, y, w, h, c); Rect(cx + off, y, w, h, c); }
  // ---- colour mixing and light ----
  static string Bl(string a, string b, double t) { string o = "#"; for (int i = 1; i < 7; i += 2) { int p = Convert.ToInt32(a.Substring(i, 2), 16), q = Convert.ToInt32(b.Substring(i, 2), 16); o += ((int)Math.Round(p + (q - p) * t)).ToString("x2"); } return o; }
  // stepped, dithered glow in solid colours (outermost first); with onlyFilled it tints existing pixels only
  public void Halo(double cx, double cy, double rx, double ry, string[] c, bool onlyFilled) {
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { double a = (x + .5 - cx) / rx, b = (y + .5 - cy) / ry, d = Math.Sqrt(a * a + b * b); if (d >= 1 || (onlyFilled && C[x, y] == null)) continue;
      double f = (1 - d) * c.Length; int k = (int)f; int i = k - 1 + ((f - k - .36) / .28 > By(x, y) ? 1 : 0); if (i >= 0) C[x, y] = c[Math.Min(i, c.Length - 1)]; } }
  // warm rim in hard steps on the side facing the fire: dir 1 = fire to the right, -1 = to the left
  public void Rim(int dir, bool fur) {
    for (int y = 0; y < H; y++) { int x = dir > 0 ? W - 1 : 0, n = 0; while (x >= 0 && x < W && C[x, y] == null) x -= dir;
      for (; x >= 0 && x < W && n < 3; x -= dir) { string c = C[x, y]; if (c == null) break; if (c == Ink || c == "#14151f") { if (fur && n == 0) C[x, y] = "#6b3a2c"; continue; } if (c == "#1b1730") { n++; continue; }
        bool light = Array.IndexOf(Fur, c) >= 0; if (light) C[x, y] = n == 0 ? "#ffc583" : "#ffe6c4"; else if (n == 0) C[x, y] = Bl(c, "#ffa850", fur ? .45 : .28); n++; } } }
  // ---- poros ----
  public static double Lx = .18; // side the light comes from: positive = right
  const string Ink = "#1a1c33", Lens = "#d9fbf8";
  static readonly string[] Fur = { "#ffffff", "#eef5fc", "#d3e2f1", "#afc6df", "#8ba6c9", "#6d88b2" };
  void Horns(int cx, double bx, double by, double u, double spread) {
    double[] hx = { 0, 6, 10.5, 12, 10.5 }, hy = { 0, -3.5, -7, -11, -14.5 }, ht = { 10.5, 9.5, 8, 5.5, 3 };
    for (int s = -1; s <= 1; s += 2) for (int pass = 0; pass < 3; pass++) for (int i = 0; i < 4; i++) for (double t = 0; t <= 1; t += .1) {
      double X = cx + s * (bx + u * spread * (hx[i] + (hx[i + 1] - hx[i]) * t)), Y = by + u * (hy[i] + (hy[i + 1] - hy[i]) * t), th = Math.Max(1.9, u * (ht[i] + (ht[i + 1] - ht[i]) * t)), k = i + t;
      if (pass == 1) { X -= th * .12 * s; Y -= th * .14; th *= .62; } if (pass == 2) { if (u < .8) continue; X -= th * .2 * s; Y -= th * .2; th *= .25; }
      string col = pass == 0 ? (k > 3 ? "#b98d5f" : "#6b4430") : pass == 1 ? (k > 3 ? "#ecd6ae" : k > 2.2 ? "#c79763" : "#98653f") : (k > 3 ? "#fff3d9" : "#d3a272");
      for (int y = (int)(Y - th); y <= Y + th; y++) for (int x = (int)(X - th); x <= X + th; x++) { double a = x + .5 - X, b = y + .5 - Y; if (a * a + b * b <= th * th / 4 + .01) Set(x, y, col); } } }
  void Fluff(int cx, int cy, double rx, double ry, int n, double amp, double pear) {
    for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { double b = (y + .5 - cy) / ry, a = (x + .5 - cx) / (rx * (1 + pear * b)), r = Math.Sqrt(a * a + b * b), tu = Tri((Math.Atan2(b, a) / (2 * Math.PI) + r * .025) * n); if (r > 1 - amp * .55 + amp * tu) continue;
      double nz = Math.Sqrt(Math.Max(0, 1 - r * r)), l = a * Lx - b * .62 + nz * .5 + .3 * (tu - .5) * r * r + (rx > 20 ? .1 * (By(x, y) - .5) : 0);
      C[x, y] = Fur[l > .3 ? 0 : l > .1 ? 1 : l > -.1 ? 2 : l > -.3 ? 3 : l > -.48 ? 4 : 5]; } }
  // the big one: square aqua glasses, blue and gold scarf, winged crest. look shifts the face sideways.
  public void Poro(int cx, int cy, int look) {
    Horns(cx, 13, cy - 13, 1, 1);
    Sym(cx, 6, cy + 17, 8, 5, "#6b4430"); Sym(cx, 7, cy + 17, 6, 4, "#98653f");
    Fluff(cx, cy, 26, 19, 24, .09, 0);
    int ty = cy - 19; Poly(new int[] { cx - 7, ty + 4, cx - 5, ty - 3, cx - 1, ty + 1, cx + 2, ty - 5, cx + 4, ty, cx + 8, ty - 2, cx + 7, ty + 4 }, "#ffffff");
    int[] tk = { -18, -7, -15, -12, 15, -11, 19, -5, -21, 3, 20, 5, -4, -13, 5, -14 }; for (int i = 0; i < tk.Length; i += 2) { Set(cx + tk[i], cy + tk[i + 1], Fur[3]); Set(cx + tk[i] + 1, cy + tk[i + 1] + 1, Fur[3]); Set(cx + tk[i] + 2, cy + tk[i + 1], Fur[3]); }
    for (int x = -25; x < 25; x++) { double a = (x + .5) / 25; int y0 = (int)Math.Round(cy + 19 * (.24 + .3 * Math.Sqrt(1 - a * a))); bool g = Tri(Math.Asin(a) * 2.2 + .5) > .7 && (x < -19 || x > -3);
      for (int j = 0; j < 6; j++) if (C[cx + x, y0 + j] != null) Set(cx + x, y0 + j, g ? (j < 2 ? "#ffd45e" : j < 5 ? "#f5b021" : "#b97a16") : (j < 2 ? "#4c8fdc" : j < 5 ? "#2a63ad" : "#173f78")); }
    int ex = cx + 11, ey = cy + 10; Rect(ex - 1, ey - 1, 8, 6, "#173f78"); Rect(ex, ey, 6, 11, "#2a63ad"); Rect(ex, ey, 2, 11, "#4c8fdc"); Rect(ex, ey + 7, 6, 2, "#f5b021"); for (int i = 0; i < 6; i += 2) Set(ex + i, ey + 11, "#ffd45e"); Rect(ex + 5, ey + 5, 1, 6, "#173f78");
    int f = cx + look; Glasses(f, cy); Eyes(f, cy, look);
    Rect(f - 4, cy, 8, 4, "#3a2838"); Set(f - 4, cy + 3, "#eef5fc"); Set(f + 3, cy + 3, "#eef5fc"); Rect(f - 2, cy, 3, 1, "#866476"); Rect(f - 1, cy + 4, 2, 1, "#6a4c5e");
    Rect(f - 6, cy + 5, 12, 1, "#6a4c5e"); Set(f - 7, cy + 4, "#6a4c5e"); Set(f + 6, cy + 4, "#6a4c5e"); Rect(f - 3, cy + 6, 6, 5, "#f2839b"); Rect(f - 3, cy + 6, 6, 1, "#c9566f"); Rect(f - 1, cy + 7, 1, 3, "#d9667f"); Rect(f + 1, cy + 8, 1, 2, "#ffb9c6"); Set(f - 3, cy + 10, "#d3e2f1"); Set(f + 2, cy + 10, "#d3e2f1");
    Sym(f, 13, cy + 4, 5, 2, "#fbcdd6");
    // winged crest on the scarf
    Grid(cx - 21, cy + 5, new string[] { "k.......", "wk....kk", "wwk..kgG", "kwwk.kkg", "kwwwkkkk", ".kwwwkrR", ".kdwwkrR", "..kdwkrr", "..kkdkrr", "....kkmr", ".....kkm", "......kk" }, "k:#3d1420 w:#f2b63a d:#9c5a1c g:#e0a032 G:#ffe9a8 r:#d0232f R:#ff6a5c m:#8c1526", true);
    Outline(Ink); }
  void Eyes(int f, int cy, int look) { int d = Math.Sign(look); Rect(f - 14 + d, cy - 7, 5, 7, "#1b1730"); Rect(f + 9 + d, cy - 7, 5, 7, "#1b1730");
    foreach (int sx in new int[] { f - 14 + d, f + 9 + d }) { Set(sx, cy - 7, Lens); Set(sx + 4, cy - 7, Lens); Set(sx, cy - 1, Lens); Set(sx + 4, cy - 1, Lens); Rect(sx + 2, cy - 6, 2, 2, "#ffffff"); Rect(sx + 1, cy - 2, 2, 1, "#5d72ad"); } }
  void Glasses(int cx, int cy) {
    int y = cy - 10; Sym(cx, 18, cy - 7, 6, 2, "#128a9c"); Rect(cx - 5, cy - 7, 10, 1, "#35dcd6"); Rect(cx - 5, cy - 6, 10, 1, "#128a9c");
    foreach (int x in new int[] { cx - 18, cx + 5 }) { Rect(x, y, 13, 13, "#128a9c"); Rect(x, y, 13, 1, "#35dcd6"); Rect(x, y, 1, 13, "#35dcd6"); Rect(x + 1, y + 1, 11, 11, "#35dcd6"); Rect(x + 1, y + 1, 6, 1, "#b4fff8"); Rect(x + 1, y + 1, 1, 4, "#b4fff8"); Rect(x + 2, y + 2, 9, 9, Lens); Rect(x + 2, y + 2, 2, 1, "#ffffff"); Rect(x + 2, y + 3, 1, 1, "#ffffff"); Rect(x + 9, y + 10, 2, 1, "#a9ece8"); Rect(x + 10, y + 9, 1, 1, "#a9ece8"); } }
  public void Shut(int f, int cy) { foreach (int x in new int[] { f - 16, f + 7 }) { Rect(x, cy - 7, 9, 7, Lens); Rect(x + 2, cy - 4, 5, 1, "#1b1730"); Rect(x + 1, cy - 3, 1, 1, "#1b1730"); Rect(x + 7, cy - 3, 1, 1, "#1b1730"); } }
  // the small ones: b = bearded, r = round, t = tiny with a pig nose
  public void Small(int cx, int cy, char kind, int look) {
    int f = cx + look; string eye = "#1b1730";
    if (kind == 'b') {
      Horns(cx, 6.5, cy - 7, .5, 1); Sym(cx, 3, cy + 8, 4, 4, "#6b4430"); Fluff(cx, cy, 12.6, 10, 15, .15, 0);
      Rect(cx - 2, cy - 11, 1, 2, "#ffffff"); Rect(cx, cy - 12, 2, 3, "#ffffff"); Set(cx + 3, cy - 10, "#ffffff");
      Sym(f, 3, cy - 7, 3, 4, eye); Set(f - 5, cy - 6, "#ffffff"); Set(f + 4, cy - 6, "#ffffff"); Sym(f, 3, cy - 9, 3, 1, "#8a5a3a");
      Grid(f - 8, cy - 4, new string[] { "s.......", "ss......", "sb......", "sbbbDDDD", "bbbDDDhD", ".bbbbbbt", ".bhbbbbb", "..bbbhbb", "...bhbbb", "....bbhb", ".....b.b" }, "s:#7a4220 b:#8f5026 h:#bd7238 D:#6e3a1c t:#f2839b", true);
      Rect(f - 2, cy - 3, 4, 2, "#3a2838"); Set(f - 1, cy - 3, "#866476"); }
    if (kind == 'r') {
      Horns(cx, 5.5, cy - 6, .4, 1.1); Sym(cx, 4, cy + 7, 4, 4, "#6b4430"); Fluff(cx, cy, 14.6, 9.4, 17, .13, .13);
      Rect(cx - 1, cy - 11, 1, 2, "#ffffff"); Rect(cx + 1, cy - 10, 2, 1, "#ffffff");
      Sym(f, 4, cy - 6, 3, 4, eye); Set(f - 6, cy - 5, "#ffffff"); Set(f + 5, cy - 5, "#ffffff");
      Rect(f - 2, cy - 2, 4, 2, "#3a2838"); Set(f - 1, cy - 2, "#866476"); Rect(f - 2, cy + 1, 4, 1, "#6a4c5e"); Set(f - 3, cy, "#6a4c5e"); Set(f + 2, cy, "#6a4c5e"); Rect(f - 1, cy + 2, 2, 1, "#f2839b");
      Sym(f, 7, cy - 1, 3, 2, "#f9b0bd"); Rect(cx - 4, cy + 6, 8, 1, "#afc6df"); Set(cx - 5, cy + 5, "#afc6df"); Set(cx + 4, cy + 5, "#afc6df"); }
    if (kind == 't') {
      Horns(cx, 4, cy - 4.4, .24, 1.8); Sym(cx, 2, cy + 5, 3, 3, "#6b4430"); Fluff(cx, cy, 8.6, 6.8, 13, .16, .06);
      Set(cx, cy - 8, "#ffffff"); Set(cx + 1, cy - 9, "#ffffff"); Rect(cx - 1, cy - 7, 3, 1, "#ffffff");
      Sym(f, 2, cy - 4, 2, 3, eye);
      Grid(f - 3, cy - 1, new string[] { ".ll", "pnp", "pnp", ".dd" }, "l:#ffc2cf p:#f7a3b6 d:#d06a84 n:#6e2a42", true); Sym(f, 5, cy - 1, 2, 1, "#ffc4cf"); Set(f - 4, cy - 4, "#b4b1d6"); Set(f + 2, cy - 4, "#b4b1d6"); }
    Outline(Ink); }
  public void SmallShut(int cx, int cy, char kind) { int o = kind == 'b' ? 3 : kind == 'r' ? 4 : 2, y = cy - (kind == 'b' ? 7 : kind == 'r' ? 6 : 4), w = kind == 't' ? 2 : 3; Sym(cx, o, y, w, w + 1, "#ffffff"); Sym(cx, o, y + w - 1, w, 1, "#1b1730"); }

  // ---- proportional mixed-case font (5x7 plus two descender rows) ----
  static string L = "a:00000E010F110F b:10101E1111111E c:00000F1010100F d:01010F1111110F e:00000E111F100E f:0304040E040404 g:00000F1111110F010E h:10101E11111111 i:10001010101010 j:02000202020202020C k:10101214181412 l:10101010101010 m:00001A15151515 n:00001E11111111 o:00000E1111110E p:00001E1111111E1010 q:00000F1111110F0101 r:00001618101010 s:00000F100E011E t:08081C08080806 u:0000111111110F v:00001111110A04 w:0000111115150A x:0000110A040A11 y:0000111111110F010E z:00001F0204081F I:1C08080808081C ':10100000000000 .:00000000000010 ,:0000000000000810 -:0000001C000000 >:10080402040810 ::00001000001000 (:02040808080402 ):08040202020408 [:0E08080808080E ]:0E02020202020E =:00001F001F0000 _:0000000000001F #:0A0A1F0A1F0A0A %:18190204081303 0:0E11131519110E 4:02060A121F0202 5:1F101E0101110E 6:0608101E11110E 7:1F010204080808 8:0E11110E11110E 9:0E11110F01020C \":0A0A0000000000";
  static Dictionary<char, int[]> G9 = Glyphs();
  static Dictionary<char, int[]> Glyphs() { Dictionary<char, int[]> d = new Dictionary<char, int[]>(); foreach (string g in F.Split(' ')) d[g[0]] = Rows(g.Substring(1)); foreach (string g in L.Split(' ')) d[g[0]] = Rows(g.Substring(2)); return d; }
  static int[] Rows(string h) { int[] r = new int[h.Length / 2]; for (int i = 0; i < r.Length; i++) r[i] = Convert.ToInt32(h.Substring(2 * i, 2), 16); return r; }
  static void Span(int[] g, out int lo, out int hi) { int m = 0; foreach (int v in g) m |= v; lo = 0; while (lo < 4 && (m >> (4 - lo) & 1) == 0) lo++; hi = 4; while (hi > 0 && (m >> (4 - hi) & 1) == 0) hi--; }
  public static int PW(string s, int k) { int w = 0; foreach (char c in s) { if (c == ' ') { w += 3; continue; } int a, b; Span(G9[c], out a, out b); w += b - a + 2 - (c == 'j' ? 1 : 0) + (c == '@' ? 2 : 0); } return (w - 1) * k; }
  public void PT(int x, int y, string s, int k, string c) {
    foreach (char ch in s) { if (ch == ' ') { x += 3 * k; continue; } int[] g = G9[ch]; int a, b; Span(g, out a, out b); if (ch == 'j') x -= k; if (ch == '@') x += k;
      for (int r = 0; r < g.Length; r++) for (int q = a; q <= b; q++) if ((g[r] >> (4 - q) & 1) == 1) Rect(x + (q - a) * k, y + r * k, k, k, c);
      x += (b - a + 2 + (ch == '@' ? 1 : 0)) * k; } }
  // ---- code: one 6-pixel column per character, coloured like an editor ----
  public void Mono(int x, int y, string s, int k, string c) {
    foreach (char ch in s) { if (ch != ' ') { int[] g = G9[ch]; int a, b; Span(g, out a, out b); int o = (4 - (b - a)) / 2;
        for (int r = 0; r < g.Length; r++) for (int q = a; q <= b; q++) if ((g[r] >> (4 - q) & 1) == 1) Rect(x + (o + q - a) * k, y + r * k, k, k, c); }
      x += 6 * k; } }
  public void Code(int x, int y, string s) {
    string[] kind = { "c", "s", "k", "e", "f", "n", "w", "p" }, col = { "#9db4d3", "#a9e6a0", "#c9a2ff", "#ff9d9d", "#6fd3ff", "#ffcf7a", "#e6f1fa", "#9fb3d1" };
    foreach (System.Text.RegularExpressions.Match m in System.Text.RegularExpressions.Regex.Matches(s, "(?<c>#.*)|(?<s>\"[^\"]*\")|(?<k>\\b(?:for|in|while|True|False|try|except)\\b)|(?<e>\\w+Error\\b)|(?<f>\\w+(?=\\())|(?<n>\\b\\d[\\d.]*)|(?<w>\\w+)|(?<p>[^\\w\\s])"))
      for (int i = 0; i < kind.Length; i++) if (m.Groups[kind[i]].Success) { Mono(x + 6 * m.Index, y, m.Value, 1, col[i]); break; } }
  public int[] Box() { int l = W, r = -1, t = H, b = -1; for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) if (C[x, y] != null) { l = Math.Min(l, x); r = Math.Max(r, x); t = Math.Min(t, y); b = Math.Max(b, y); } return new int[] { l, r, t, b }; }

  // ---- ice den: faceted walls addressed by global row, so separate strips line up ----
  static double[][] Wall(int seed) { List<double[]> p = new List<double[]>(); double y = -20; int k = 0; while (y < 1100) { p.Add(new double[] { y, 3.5 + 7.5 * Rnd(k, seed) * (k % 2 == 0 ? 1 : .55) }); y += 8 + 8 * Rnd(k, seed + 7); k++; } return p.ToArray(); }
  static double[][] WL = Wall(5), WR = Wall(11);
  public void Cave(int y0, int top, int total, int warmFrom) {
    string[] bg = { "#17305a", "#142b53", "#14264b", "#182347", "#1f2043", "#271e3f", "#2b1d3a" };
    for (int y = 0; y < H; y++) { int Y = y0 + y; double f = (Y - top) * (bg.Length - 1) / (double)total, warm = Math.Max(0, Math.Min(1, (Y - warmFrom) / 70.0));
      for (int side = 0; side < 2; side++) { double[][] p = side == 0 ? WL : WR; int k = 0; while (p[k + 1][0] <= Y) k++; double q = (Y - p[k][0]) / (p[k + 1][0] - p[k][0]), grow = p[k + 1][1] - p[k][1]; int w = (int)(p[k][1] + grow * q);
        for (int i = 0; i < W / 2; i++) { int x = side == 0 ? i : W - 1 - i, e = w - 1 - i; string c;
          if (e < -1) c = Mix(bg, f, x, Y); else if (e == -1) c = "#0c1530";
          else { bool plane = i < (k % 2 == 0 ? w * q : w * (1 - q)); c = plane ? "#24496f" : (k % 3 == 0 ? "#356a96" : "#2c5c87"); if (e == 0) c = grow > 1 ? "#a9d2e8" : grow > 0 ? "#6ea4c6" : "#3f7aa6"; else if ((int)p[k][0] == Y - 1 && i > 1) c = "#1a3a5c"; if (warm > 0) c = Bl(c, "#e09a5a", warm * (e == 0 ? .6 : e == 1 ? .35 : .16)); }
          C[x, y] = c; } } } }
  public void Icicles(string snow) {
    for (int k = -1; k < 40; k++) { double cx = k * 8.6 + 4 * Rnd(k, 21), len = 4 + 13 * Math.Pow(Rnd(k, 33), 1.6), hw = 2.6 + 2 * Rnd(k, 44); if (cx > 24 && cx < 126) len = Math.Min(len, 5);
      for (int x = (int)(cx - hw); x <= cx + hw; x++) { double s = (x + .5 - cx) / hw, q = Math.Abs(s); if (q > 1) continue; int n = 3 + (int)(len * (1 - q)); for (int y = 0; y < n; y++) Set(x, y, y < 2 ? snow : s < -.15 ? "#d9edf7" : s < .4 ? "#9bc4de" : "#6496bd"); } }
    for (int x = 0; x < W; x++) for (int y = 0; y < 3; y++) if (y < 2 || C[x, y] == null) Set(x, y, snow); }
  public void Ledge(int x, int y, int w) { // snow-capped shelf with small icicles
    Rect(x, y, w, 1, "#ffffff"); Rect(x - 1, y + 1, w + 2, 1, "#dcecf6"); Rect(x, y + 2, w, 1, "#8fb6d0");
    for (int i = 0; i < w; i++) { if (Rnd(i / 2, y) > .62) Set(x + i, y - 1, "#eef7fc"); double r = Rnd(i, y + 3); if (r > .8) Rect(x + i, y + 3, 1, r > .95 ? 2 : 1, "#8fb6d0"); } }
  public void Prism(int x, int b, int w, int h, int lean, bool litRight) { // straight-sided crystal with an angled tip, warm edge on the fire side
    int t = w; Poly(new int[] { x - 1, b, x - 1 + lean, b - h + t, x + w / 2 + lean, b - h - 1, x + w + 1 + lean, b - h + t, x + w + 1, b }, Ink);
    Poly(new int[] { x, b, x + lean, b - h + t, x + w / 2 + lean, b - h, x + w / 2, b }, litRight ? "#2c6c7a" : "#4fa9a8"); Poly(new int[] { x + w / 2, b, x + w / 2 + lean, b - h, x + w + lean, b - h + t, x + w, b }, litRight ? "#4fa9a8" : "#2c6c7a"); int e = litRight ? x + w - 1 : x; Line(e, b - 1, e + lean, b - h + t, 1, "#ffc58a"); }
  public void Corners(bool top) { int[] n = { 4, 2, 1, 1 }; for (int i = 0; i < 4; i++) { int y = top ? i : H - 1 - i; for (int x = 0; x < n[i]; x++) { C[x, y] = null; C[W - 1 - x, y] = null; } } }
  public string Svg() { // one path per colour, built from the largest runs and stacked rows
    Dictionary<string, StringBuilder> d = new Dictionary<string, StringBuilder>(); List<string> order = new List<string>(); bool[,] done = new bool[W, H];
    for (int y = 0; y < H; y++) for (int x = 0; x < W; ) {
      string c = C[x, y]; if (c == null || done[x, y]) { x++; continue; }
      int s = x; while (x < W && C[x, y] == c && !done[x, y]) x++;
      int h = 1; for (bool ok = true; ok && y + h < H; ) { for (int i = s; i < x; i++) if (C[i, y + h] != c || done[i, y + h]) { ok = false; break; } if (ok) h++; }
      for (int j = y; j < y + h; j++) for (int i = s; i < x; i++) done[i, j] = true;
      if (!d.ContainsKey(c)) { d[c] = new StringBuilder(); order.Add(c); }
      d[c].Append("M" + s + " " + y + "h" + (x - s) + "v" + h + "h-" + (x - s) + "z"); }
    StringBuilder o = new StringBuilder();
    foreach (string c in order) o.Append("<path fill=\"" + c + "\" d=\"" + d[c] + "\"/>");
    return o.ToString(); }
}
'@

function New-Px($w, $h) { New-Object Px $w, $h }

# ---------- palette ----------
$ink='#070b18'; $teal='#3fe0c8'; $gold='#d9b56a'; $white='#eef6ff'; $none=[NullString]::Value; $editor='#0c1429'; $edge='#2a426c'
$sky='#070a1c','#0a1128','#0d1a38','#112648','#163458','#1c4567','#265a76'
$pineNear='#eaf5fb','#a9c9de','#2f7a78','#1d5563','#123a4c'; $pineFar='#a8cddc','#6f9db6','#255c6c','#1b4a5c','#143a4c'
$snowRamp='#ffffff','#e6f2f9','#cde2ef','#b2cfe2','#9bbdd6'; $title='#ffffff','#f3fffc','#d6fff6','#a5f2e4','#6fdccf'

# ---------- the global grid: everything starts at x=20 and ends at x=300; code lines are 12 apart ----------
$L=20; $R=300; $row=12; $bar=24; $pad=8

# ---------- idle animation shared by the strips; each file only gets the classes it uses ----------
$idle=[ordered]@{
 blink='@keyframes blink{0%,93.9%{opacity:0}94%,100%{opacity:1}}.blink{opacity:0;animation:blink 4.5s step-end infinite}'
 breathe='@keyframes breathe{50%{transform:translateY(1px)}}.breathe{animation:breathe 3s steps(1) infinite}'
 star='@keyframes star{0%,100%{opacity:1}50%{opacity:.15}}.star{animation:star 4s steps(4) infinite}'
 aurora='@keyframes aurora{0%,100%{opacity:1}50%{opacity:.45}}.aurora{animation:aurora 9s steps(12) infinite}'
 smoke='@keyframes smoke{0%{opacity:0;transform:none}20%{opacity:.55}100%{opacity:0;transform:translate(16px,-2px)}}.smoke{opacity:0;animation:smoke 6s steps(15) infinite}'
 snow='@keyframes snow{from{transform:translate(0,-3px)}to{transform:translate(-14px,104px)}}.snow{animation:snow 15s steps(104) infinite}'
 step='@keyframes step{0%{opacity:1}50%,100%{opacity:0}}.step{opacity:0;animation:step .5s step-end infinite}.step:first-of-type{opacity:1}'
 flame='@keyframes flame{0%{opacity:1}33.4%,100%{opacity:0}}.flame{opacity:0;animation:flame .9s step-end infinite}.flame:first-of-type{opacity:1}'
 flicker='@keyframes flicker{0%,100%{opacity:1}30%{opacity:.55}60%{opacity:.8}}.flicker{animation:flicker 2.2s steps(3) infinite}'
 pulse='@keyframes pulse{0%,100%{opacity:1}50%{opacity:.3}}.pulse{animation:pulse 3.4s steps(6) infinite}'
 nudge='@keyframes nudge{50%{transform:translateX(2px)}}.nudge{animation:nudge 1.6s steps(1) infinite}'
 ember='@keyframes ember{0%{opacity:0;transform:none}5%,80%{opacity:1}100%{opacity:0;transform:translate(var(--x),var(--y))}}.ember{opacity:0;animation:ember 11s steps(50) infinite}'
}
# $code holds the animations that are tied to a line of the visible code
function Save-Svg($name, $h, $label, $body, $code=@{}) {
  $css=''; foreach ($set in $idle,$code) { foreach ($k in $set.Keys) { if ($body.Contains("class=`"$k`"")) { $css+=$set[$k] } } }
  $svg="<svg xmlns=`"http://www.w3.org/2000/svg`" viewBox=`"0 0 320 $h`" width=`"960`" height=`"$($h*3)`" shape-rendering=`"crispEdges`" role=`"img`" aria-label=`"$label`"><title>$label</title><style>$css@media(prefers-reduced-motion:reduce){*{animation:none!important}.snow{display:none}}</style>$body</svg>"
  [IO.File]::WriteAllText((Join-Path $out "$name.svg"), $svg, (New-Object Text.UTF8Encoding $false))
}

# ---------- characters ----------
# o = the big one with glasses, b = bearded, r = round, t = tiny. Feet touch the bottom edge.
$size=@{ o=@(64,31,54); b=@(32,17,30); r=@(38,16,28); t=@(24,11,20) }
function Get-Sprite([string]$kind,[int]$look,[double]$light,[int]$rim,[bool]$asleep=$false) {
  $w=$size[$kind][0]; $cy=$size[$kind][1]; $h=$size[$kind][2]; $cx=$w/2; [Px]::Lx=$light; $a=New-Px $w $h; $b=New-Px $w $h
  if ($kind -eq 'o') { $a.Poro($cx,$cy,$look); $b.Shut($cx+$look,$cy) } else { $a.Small($cx,$cy,$kind,$look); $b.SmallShut($cx+$look,$cy,$kind) }
  if ($asleep) { $a.SmallShut($cx+$look,$cy,$kind) }; if ($rim) { $a.Rim($rim,$true) }
  @{ W=$w; H=$h; Svg=$a.Svg(); Blink=$b.Svg() }
}
function Add-Sprite($p,$cx,$ground,$class,$delay,$eyes='') {
  if (-not $eyes) { $eyes="class=`"blink`" style=`"animation-delay:-${delay}s`"" }
  "<g transform=`"translate($($cx-$p.W/2) $($ground-$p.H))`"><g class=`"$class`" style=`"animation-delay:-${delay}s`">$($p.Svg)<g $eyes>$($p.Blink)</g></g></g>"
}
# tiny cats: a black and grey tabby and a solid Russian blue
$tabby='k:#14151f f:#7b8290 s:#262834 d:#5b6170 p:#b97c88 e:#f0b93c n:#d98595 u:#14151f'; $russian='k:#1a1c33 f:#6f86b0 s:#6f86b0 d:#506386 p:#d596a3 e:#7be08c n:#3e4d70 u:#1a1c33'
$walk='............k....k..','.kk........kpk..kpk.','kffk.......kfskkskfk','kfkk.......kfsfsfsfk','ksk........kfefffefk','kffkkkkkkkkkfeffnefk','.kfsfsffsffskfffffk.','..kffsffsffsfkkkkk..','..kffsffsffsffk.....','..kddddddddddfk.....'
$legsA='.kfkkdkkkkdkkfk.....','.kfk.kfk.kfk.kfk....','.kk...kk..kk..kk....'; $legsB='..kfdkkkkkkdfk......','...kfk....kfk.......','...kkk....kkk.......'
$curl='..........k......k.','.........kpk....kpk','...kkkkkkkpfkkkkfpk','.kkfsffsfkfsfssfsfk','kffsffsffkffffffffk','kffsffsffkfuuffuufk','kffsffsffkfffnnfffk','kfffffffffkffffffk.','kddfffffffkkkkkkk..','.kffsffsffsffsffk..','..kkkkkkkkkkkkk....'
$sit='.k....k.....','kpk..kpk....','kffkkffk....','kffffffk....','kfeffefk....','kfeffefk....','.kffnfkk....','.kfffffk..k.','.kffffffkkfk','.kfdffdfkkfk','.kfdffdffkfk','.kfkffkffffk','.kkkkkkkkkk.'
function Get-Cat([string[]]$rows,[string]$pal,[int]$rim) { $w=($rows | Measure-Object Length -Maximum).Maximum; $a=New-Px $w $rows.Count; $a.Grid(0,0,$rows,$pal,$false); if ($rim) { $a.Rim($rim,$false) }; $a.Svg() }
# walking and standing legs are separate, so the cats only walk while cats.walk() runs
function Get-Walk($pal) { "$(Get-Cat $walk $pal 0)<g transform=`"translate(0 10)`"><g class=`"stand`">$(Get-Cat $legsA $pal 0)</g><g class=`"stride`"><g class=`"step`">$(Get-Cat $legsA $pal 0)</g><g class=`"step`" style=`"animation-delay:-.25s`">$(Get-Cat $legsB $pal 0)</g></g></g>" }
# ---------- shared parts ----------
function Get-Stars($points) { $s=''; $still=''; $n=0; foreach ($p in $points) { $d="M$($p[0]) $($p[1])h1v1h-1z"; if ($n%5 -eq 0) { $d+="M$($p[0]-1) $($p[1])h3v1h-3zM$($p[0]) $($p[1]-1)h1v3h-1z" }; if ($n%5 -lt 2) { $s+="<path class=`"star`" style=`"animation-delay:-$([math]::Round($n*.7%4,1))s`" fill=`"#dff6ff`" d=`"$d`"/>" } else { $still+=$d }; $n++ }; "$s<path fill=`"#9fc4dc`" d=`"$still`"/>" }
function Get-Spark($points,$color) { $d=''; foreach ($p in $points) { $z=$p[2]; $d+="M$($p[0]-$z) $($p[1])h$(2*$z+1)v1h-$(2*$z+1)zM$($p[0]) $($p[1]-$z)h1v$(2*$z+1)h-1z" }; "<path fill=`"$color`" d=`"$d`"/>" }
function Test-Fit($width,$max,$what) { if ($width -gt $max) { throw "too wide ($width > $max): $what" } }
# one editor pane: a file tab on top, then a plain body
function New-Pane($h,$file) {
  $c=New-Px 320 $h; $c.Rect(0,0,320,$h,$editor); $c.Rect(0,0,320,$bar,'#070c1b'); $c.Rect(0,0,320,1,$edge); $c.Rect(0,$bar-1,320,1,$edge)
  $w=[Px]::PW($file,2)+18; $c.Rect($L-9,2,$w,$bar-2,$edge); $c.Rect($L-8,2,$w-2,$bar-2,$editor); $c.Rect($L-9,2,$w,2,$teal)
  $t=New-Px 320 $h; $t.PT($L,6,$file,2,'#fff'); $t.Tint($title,6,20); $c.Blit($t,0,0); $c.Rect(0,0,1,$h,$edge); $c.Rect(319,0,1,$h,$edge); $c
}
function Add-Code($c,$x,$y,[string[]]$lines,$max) { $n=1; foreach ($t in $lines) { Test-Fit ($x+6*$t.Length-1) $max $t; $c.Mono($x-12,$y,"$n",1,'#5f7aa6'); $c.Code($x,$y,$t); $y+=$row; $n++ } }
# the bar that marks the running line
function Get-Bar($x,$y,$w,$class) { $at=if($class){" class=`"$class`""}else{''}; "<g$at><path fill=`"#1d3360`" d=`"M$x $($y-3)h${w}v12h-${w}z`"/><path fill=`"#ffcf7a`" d=`"M$x $($y-3)h2v12h-2z`"/></g>" }
function Get-Moves($name,$seconds,$at,$lines,$rest=0) { $k=''; for ($i=0;$i -lt $at.Count;$i++) { $k+="$($at[$i])%{transform:translateY($($lines[$i]*$row)px)}" }; "@keyframes $name{${k}100%{transform:translateY($($lines[-1]*$row)px)}}.$name{transform:translateY($($rest*$row)px);animation:$name ${seconds}s step-end infinite}" }
# item i of n equal turns; the first one is what a still image shows
function Get-Turn($name,$seconds,$n) { "@keyframes $name{0%{opacity:1}$([math]::Round(100/$n,3))%,100%{opacity:0}}.$name{opacity:0;animation:$name ${seconds}s step-end infinite}" }
function Get-Delay($seconds,$n,$i) { if ($i) { "style=`"animation-delay:-$([math]::Round($seconds-$i*$seconds/$n,3))s`"" } else { 'style="opacity:1"' } }
function Get-Text($x,$y,$text) { $w=6*$text.Length; $t=New-Px $w 9; $t.Code(0,0,$text); "<g transform=`"translate($x $y)`">$($t.Svg())</g>" }
$fill='#16264a','#121f3e','#0f1a34'

# ---------- 1. banner: the valley, and the loop that moves it ----------
$W=320; $H=104
$bg=New-Px $W $H; $bg.Grad(0,0,$W,78,$sky); $bg.Rect(0,78,$W,26,$sky[6]); $bg.Corners($true)
$stars=Get-Stars @(@(10,8),@(27,5),@(52,9),@(84,6),@(118,9),@(147,5),@(178,9),@(203,6),@(216,24),@(14,36),@(6,49),@(290,9),@(309,22),@(303,44),@(219,48),@(286,30))
$au=New-Px $W $H; $au.Aurora(41,.5)
$mo=New-Px $W $H; $mo.Glow(252,25,46,42,'#8fe6dc',.42,7); $mo.Moon(252,24.5,20)
$la=New-Px $W $H; $far='#7fb0c4','#4d7c98','#2f5f7c','#234c69'; $mid='#d3ebf2','#7fa9c4','#2c5a77','#1b3f5b'
foreach ($m in @(20,58,9),@(70,61,7),@(118,60,8),@(168,61,8),@(222,58,9),@(296,56,8)) { $la.Mountain($m[0],$m[1],1.7,86,$m[2],$far) }
foreach ($m in @(-4,59,9),@(44,65,7),@(95,67,6),@(144,66,7),@(196,64,8),@(322,58,9)) { $la.Mountain($m[0],$m[1],1.35,90,$m[2],$mid) }
$hz=New-Px $W $H; for ($y=70;$y -lt 86;$y++) { $hz.Rect(0,$y,$W,1,('#9fd8e0'+([int](($y-68)*4)).ToString('x2'))) }
$gr=New-Px $W $H; foreach ($t in @(66,61,15),@(74,64,13),@(82,62,15),@(126,63,14),@(186,60,17),@(195,64,13),@(236,62,15)) { $gr.Pine($t[0],$t[1],$t[2],$pineFar) }
$gr.Hill(79,2,29,1,9,.6,5,@('#cfe6f1','#a3c6db','#84adc9','#6b97b8'))
# cabin, its chimney right above the campfire at the bottom of the page
$gr.Rect(143,71,22,10,$ink); $gr.Rect(144,71,20,9,'#6e4a38'); foreach ($y in 73,76,79) { $gr.Rect(144,$y,20,1,'#523528') }; $gr.Rect(158,59,4,8,$ink); $gr.Rect(159,60,2,7,'#7d5f58'); $gr.Rect(158,58,4,2,'#eaf5fb')
for ($i=0;$i -lt 8;$i++) { $q=[int]($i*.4); $gr.Rect(150-$i-$q,63+$i,2*($i+3)+2*$q+2,1,$ink); $gr.Rect(151-$i-$q,63+$i,2*($i+2)+2*$q+2,1,$(if($i -lt 5){'#f2f9fd'}elseif($i -lt 7){'#c3dcea'}else{'#8fb3cc'})) }
$gr.Rect(147,73,5,5,$ink); $gr.Rect(148,74,3,3,'#ffd76e'); $gr.Rect(156,73,5,7,$ink); $gr.Rect(157,74,3,6,'#a9713f'); $gr.Rect(157,74,3,2,'#ffc04d')
$gr.Ell(144,81.5,8,2.2,'#dcebf4'); $gr.Ell(165,81.5,6,2,'#dcebf4'); $gr.Rect(140,82,30,2,'#c3dcea')
$gl=New-Px $W $H; $gl.Glow(150,76,15,11,'#ffb84d',.5,5)
$fg=New-Px $W $H; foreach ($t in @(8,55,30),@(23,65,20),@(312,60,26)) { $fg.Pine($t[0],$t[1],$t[2],$pineNear) }
$fg.Hill(88,2.2,37,1.2,11,2.2,4,$snowRamp)
for ($x=0;$x -lt $W;$x++) { if (($x*29+5)%41 -eq 9) { $fg.Rect($x,97+($x%5),5,1,'#ffffff') }; if (($x*17+3)%53 -eq 4) { $fg.Rect($x,95+($x%7),3,1,'#a9c8dd') } }
foreach ($q in @(260,99.5,32,3.6),@(185,96.5,16,2.2),@(210,97,18,2.4),@(292,100.5,12,2)) { $fg.Ell($q[0],$q[1],$q[2],$q[3],'#86a9c8') }
# name and what I do
$sc=New-Px $W $H; $sc.Glow(106,34,136,34,'#060c1e',.5,6)
$tag='Machine learning, backend and cloud'; $sh=New-Px $W $H; $sh.PT($L,17,'HEMING YANG',3,'#12506a'); $ti=New-Px $W $H; $ti.PT($L,15,'HEMING YANG',3,'#fff'); $ti.Tint($title,15,35); $sh.Blit($ti,0,0); $x=$L; foreach ($q in $tag.Split(' ')) { $sh.PT($x,43,$q,1,'#e2f7fb'); $x+=[Px]::PW($q,1)+5 }; $sh.Outline('#081226')
$smoke=''; foreach ($i in 0,1,2) { $smoke+="<path class=`"smoke`" style=`"animation-delay:-$($i*2)s`" fill=`"#cfe0ec`" d=`"M159 55h3v1h1v2h-1v1h-3v-1h-1v-2h1z`"/>" }
$snow=''; for ($i=0;$i -lt 20;$i++) { $z=if($i%6){1}else{2}; $t=if($i%6){15}else{10}; $snow+="<path class=`"snow`" style=`"animation-duration:${t}s;animation-delay:-$([math]::Round(($i*1.37)%$t,1))s`" fill=`"$(if($i%6){'#dcebf5'}else{'#ffffffcc'})`" d=`"M$(($i*53+7)%330) 0h${z}v${z}h-${z}z`"/>" }
$shade=New-Px 50 4; $shade.Ell(11,2,10,1.6,'#86a9c8'); $shade.Ell(38,2,10,1.6,'#86a9c8')
# one 14 second loop: walk right (5s), blink (2s), hop (2s), walk back (5s)
$a=35.71; $b=50; $d=64.29; $run=@{
 hl=Get-Moves 'hl' 14 @(0,$a,$b,$d) @(0,1,2,3)
 roam="@keyframes roam{0%{transform:translateX(0) scaleX(1);animation-timing-function:steps(44)}$a%,64.28%{transform:translateX(88px) scaleX(1)}$d%{transform:translateX(88px) scaleX(-1);animation-timing-function:steps(44)}99.99%{transform:translateX(0) scaleX(-1)}100%{transform:translateX(0) scaleX(1)}}.roam{animation:roam 14s infinite}"
 tick="@keyframes tick{0%{transform:none;animation-timing-function:steps(22)}$a%,$d%{transform:translateY(-264px);animation-timing-function:steps(22)}100%{transform:none}}.tick{animation:tick 14s infinite}"
 stand="@keyframes stand{0%{opacity:0}$a%{opacity:1}$d%,100%{opacity:0}}.stand{animation:stand 14s step-end infinite}"
 stride="@keyframes stride{0%{opacity:1}$a%{opacity:0}$d%,100%{opacity:1}}.stride{opacity:0;animation:stride 14s step-end infinite}"
 wink='@keyframes wink{0%{opacity:0}37.5%,43%{opacity:1}40%,46%,100%{opacity:0}}.wink{opacity:0;animation:wink 14s step-end infinite}'
 awake='@keyframes awake{0%{opacity:1}37.5%,43%{opacity:0}40%,46%,100%{opacity:1}}.awake{animation:awake 14s step-end infinite}'
 leap='@keyframes leap{0%,51.5%,57%,58.5%,64%,100%{transform:none}53.5%,55%,60.5%,62%{transform:translateY(-5px)}}.leap{animation:leap 14s steps(3) infinite}'
 up='@keyframes up{0%{opacity:0}52.8%,59.8%{opacity:1}55.8%,62.8%,100%{opacity:0}}.up{opacity:0;animation:up 14s step-end infinite}'
 down='@keyframes down{0%{opacity:1}52.8%,59.8%{opacity:0}55.8%,62.8%,100%{opacity:1}}.down{animation:down 14s step-end infinite}'
}
$body=$bg.Svg()+$stars+"<g class=`"aurora`">$($au.Svg())</g>"+$mo.Svg()+$la.Svg()+$hz.Svg()+$gr.Svg()+$smoke+"<g class=`"flicker`">$($gl.Svg())</g>"+$fg.Svg()+"<clipPath id=`"sky`"><path clip-rule=`"evenodd`" d=`"M0 0h320v104H0zM17 12h187v42H17z`"/></clipPath><g clip-path=`"url(#sky)`">$snow</g>"+$sc.Svg()+$sh.Svg()
$body+="<g transform=`"translate(48 97)`"><g class=`"roam`"><g transform=`"translate(-24 -2)`">$($shade.Svg())</g><g transform=`"translate(-24 -13)`">$(Get-Walk $tabby)</g><g transform=`"translate(4 -13)`">$(Get-Walk $russian)</g></g></g>"
$we='class="wink"'; $body+=(Add-Sprite (Get-Sprite 'b' 1 .18 0) 186 98 'breathe' .4 $we)+(Add-Sprite (Get-Sprite 'r' -1 .18 0) 211 99 'breathe' 1.7 $we)+(Add-Sprite (Get-Sprite 'o' 0 .18 0) 260 101 'breathe' 1.1 $we)+(Add-Sprite (Get-Sprite 't' -1 .18 0) 292 102 'leap' 0 $we)
$lines='snow.start()','while True:','    cats.walk(+88)','    poros.blink()','    tiny.hop(2)','    cats.walk(-88)'; $ph=$bar+$pad+$row*$lines.Count+$pad-3; $y=$bar+$pad; $vx=196
$c=New-Pane $ph 'valley.py'; $e=New-Px 320 $ph; Add-Code $e $L $y $lines ($vx-8); foreach ($q in @(2,'cats.x ='),@(3,'eyes   ='),@(4,'tiny.y ='),@(5,'cats.x =')) { $e.Mono($vx,$y+$row*$q[0],$q[1],1,'#9db4d3') }
$num=New-Px 12 276; for ($i=0;$i -le 22;$i++) { $num.Mono(0,12*$i,"$(4*$i)",1,'#ffcf7a') }; $vals=''; $vv=$vx+54
foreach ($i in 2,5) { $q=$y+$row*$i; $vals+="<clipPath id=`"v$i`"><path d=`"M$vv ${q}h12v8h-12z`"/></clipPath><g clip-path=`"url(#v$i)`"><g transform=`"translate($vv $q)`"><g class=`"tick`">$($num.Svg())</g></g></g>" }
foreach ($q in @(3,'open','awake'),@(3,'shut','wink'),@(4,'0','down'),@(4,'5','up')) { $t=New-Px 24 9; $t.Mono(0,0,$q[1],1,'#ffcf7a'); $vals+="<g transform=`"translate($vv $($y+$row*$q[0]))`"><g class=`"$($q[2])`">$($t.Svg())</g></g>" }
function Add-Running($e) { $st='running'; $sx=$R-[Px]::PW($st,1); $e.PT($sx,9,$st,1,'#9db4d3'); "<path class=`"pulse`" fill=`"#6fe08a`" d=`"M$($sx-9) 10h4v1h1v4h-1v1h-4v-1h-1v-4h1z`"/>" }
$dot=Add-Running $e; $body+="<g transform=`"translate(0 104)`">$($c.Svg())$(Get-Bar 1 ($y+2*$row) 318 'hl')$($e.Svg())$vals$dot</g>"
$bannerAlt="Heming Yang. $tag. A pixel-art poro family and their two tiny cats in a snowy valley, with the running code that moves them."
Save-Svg '1-banner' (104+$ph) $bannerAlt $body $run

# ---------- 2. about: each line lights up a part of the portrait ----------
$lines="# Hi, I'm Heming.",'name = "Heming Yang"','work = "Full-time builder @ SCE"','alum = "UC Berkeley"','game = "League of Legends"','rank = "Peak Grandmaster"'
$box=72; $H=$bar+$pad+$box+$pad; $y=$bar+$pad+2; $px=$R-$box; $py=$bar+$pad; $c=New-Pane $H 'about.py'; $e=New-Px 320 $H; Add-Code $e $L $y $lines ($px-8)
$o=New-Px $box $box; $o.Grad(0,0,$box,$box,$sky); $o.Aurora(40,.45); $o.Glow(36,38,32,30,'#6fe0d4',.35,6); $o.Hill(58,1.5,13,.8,5,1,4,$snowRamp); [Px]::Lx=.18; $me=New-Px $box $box; $me.Poro(35,52,2); $bl=New-Px $box $box; $bl.Shut(37,52)
$fr=New-Px $box $box; $fr.Frame(0,0,$box,$box,$edge)
$look=@{ hl=Get-Moves 'hl' 10 @(0,20,40,60,80) @(0,1,2,3,4); say=Get-Turn 'say' 10 5
 jump='@keyframes jump{0%,3%,10%,17%,100%{transform:none}6%,13%{transform:translateY(-4px)}}.jump{animation:jump 10s steps(3) infinite}'
 glasses='@keyframes glasses{0%{opacity:0}22%,30%{opacity:1}26%,36%,100%{opacity:0}}.glasses{opacity:0;animation:glasses 10s step-end infinite}'
 scarf='@keyframes scarf{0%{opacity:0}42%,50%{opacity:1}46%,56%,100%{opacity:0}}.scarf{opacity:0;animation:scarf 10s step-end infinite}'
 wink='@keyframes wink{0%{opacity:0}63%,71%{opacity:1}66%,74%,100%{opacity:0}}.wink{opacity:0;animation:wink 10s step-end infinite}'
 crest='@keyframes crest{0%{opacity:0}82%,90%{opacity:1}86%,96%,100%{opacity:0}}.crest{opacity:0;animation:crest 10s step-end infinite}' }
$gs=New-Px $box $box; foreach ($x in 21,44) { $gs.Line($x+2,51,$x+8,45,2,'#ffffff'); $gs.Line($x+7,51,$x+9,49,1,'#ffffff') }; $gs=$gs.Svg()+(Get-Spark @(@(17,41,3),@(57,42,2)) '#ffffff')
$sf=Get-Spark @(@(30,67,2),@(40,69,2),@(50,66,2),@(47,60,1),@(59,61,2)) '#fff3c4'; $cr=Get-Spark @(@(12,57,2),@(21,56,3),@(30,59,2),@(26,68,2)) '#ffe58a'
$body=$c.Svg()+(Get-Bar 1 ($y+$row) ($px-5) 'hl')+$e.Svg()+"<g transform=`"translate($px $py)`">$($o.Svg())$(Get-Stars @(@(9,12),@(20,8),@(54,9),@(64,19),@(8,26),@(38,10)))<g class=`"jump`">$($me.Svg())<g class=`"wink`">$($bl.Svg())</g><g class=`"glasses`">$gs</g><g class=`"scarf`">$sf</g><g class=`"crest`">$cr</g></g>$($fr.Svg())</g>"
$i=0; foreach ($t in 'poro.jump()','glasses.shine()','scarf.shine()','poro.blink()','crest.shine()') { $body+="<g class=`"say`" $(Get-Delay 10 5 $i)>$(Get-Text ($R-6*$t.Length+1) 9 $t)</g>"; $i++ }
$aboutAlt="About me. Hi, I'm Heming. Full-time builder at SCE. UC Berkeley alum. League of Legends, peak Grandmaster."
Save-Svg '2-about' $H $aboutAlt $body $look

# ---------- 3. skills: six equal columns, 30 pixel tiles, 50 apart; a loop lights them one by one ----------
function Add-Link($c,$x,$y,$a,$b) { $c.Rect($x+2,$y,10,3,$a); $c.Rect($x,$y+2,3,7,$a); $c.Set($x+1,$y+1,$a); $c.Set($x+12,$y+1,$a); $c.Rect($x+2,$y+8,10,3,$b); $c.Rect($x+11,$y+2,3,7,$b); $c.Set($x+1,$y+9,$b); $c.Set($x+12,$y+9,$b) }
$icons=@{
 python={ param($c) $c.Rect(18,6,10,5,'#4b8bbe'); $c.Rect(14,11,14,5,'#4b8bbe'); $c.Rect(14,11,4,8,'#4b8bbe'); $c.Set(20,8,$white); $c.Rect(20,16,14,5,'#ffd43b'); $c.Rect(30,11,4,8,'#ffd43b'); $c.Rect(20,21,10,5,'#ffd43b'); $c.Rect(18,16,2,3,'#4b8bbe'); $c.Set(27,23,$ink); $c.Rect(18,10,6,1,'#2f6690'); $c.Rect(24,21,6,1,'#c99f1c') }
 numpy={ param($c) $c.Poly(@(24,5,34,10,24,15,14,10),'#8fd0f5'); $c.Poly(@(14,10,24,15,24,27,14,21),'#4d9fd6'); $c.Poly(@(34,10,34,21,24,27,24,15),'#2f6fa8'); $c.Line(19,8,29,13,1,$white); $c.Line(29,8,19,13,1,$white); $c.Line(14,16,24,21,1,$white); $c.Line(24,21,33,16,1,'#9cc9ec'); $c.Line(19,13,19,23,1,$white); $c.Line(29,13,29,23,1,'#9cc9ec') }
 pytorch={ param($c) $c.Ell(24,18,10,10,'#ee4c2c'); $c.Poly(@(24,2,24,12,15,14,17,10),'#ee4c2c'); $c.Ell(24,18.5,6,6,$none); $c.Poly(@(25,0,40,0,40,13,31,13,27,11,25,11),$none); $c.Rect(28,7,3,3,'#ee4c2c'); $c.Rect(15,14,2,6,'#ff8a6c'); $c.Rect(28,24,4,1,'#b93317') }
 typescript={ param($c) $c.Rect(13,5,22,22,'#3178c6'); $c.Rect(13,26,22,1,'#1f5490'); $c.Rect(13,5,22,1,'#5b9be0'); $c.PT(21,17,'TS',1,'#ffffff') }
 react={ param($c) for ($a=0;$a -lt 360;$a+=3) { $t=$a*[math]::PI/180; foreach ($r in 0,60,120) { $q=$r*[math]::PI/180; $x=11*[math]::Cos($t); $y=4*[math]::Sin($t); $c.Set([int](24+$x*[math]::Cos($q)-$y*[math]::Sin($q)),[int](16+$x*[math]::Sin($q)+$y*[math]::Cos($q)),'#61dafb') } }; $c.Rect(23,15,3,3,$white) }
 git={ param($c) $c.Poly(@(24,4,36,16,24,28,12,16),'#f05033'); $c.Line(24,11,24,22,1,$white); $c.Line(24,13,28,17,1,$white); $c.Rect(23,9,3,3,$white); $c.Rect(23,20,3,3,$white); $c.Rect(28,16,3,3,$white) }
 go={ param($c) $c.PT(16,9,'GO',2,'#00add8'); $c.Rect(13,11,2,2,'#7fe0f5'); $c.Rect(13,15,2,2,'#00add8'); $c.Rect(13,19,2,2,'#7fe0f5') }
 java={ param($c) $c.Line(20,12,22,9,2,'#f89820'); $c.Line(22,9,20,5,2,'#f89820'); $c.Line(26,13,28,9,2,'#ffb75a'); $c.Line(28,9,26,4,2,'#ffb75a'); $c.Rect(30,17,6,6,'#5382a1'); $c.Rect(31,19,3,2,'#0c1730'); $c.Poly(@(14,16,32,16,29,25,17,25),'#5382a1'); $c.Rect(14,16,18,1,'#a9cbe0'); $c.Rect(16,17,2,6,'#7fa9c6'); $c.Rect(12,26,22,1,'#7fa9c6') }
 c={ param($c) $c.Poly(@(24,4,35,10,35,22,24,28,13,22,13,10),'#5c8dbc'); $c.Poly(@(24,16,35,10,35,22,24,28),'#3a6596'); $c.Poly(@(24,16,24,28,13,22),'#4a79a9'); $c.PT(19,9,'C',2,'#ffffff') }
 sklearn={ param($c) $c.Ell(28.5,13,8.5,8,'#f89939'); $c.Ell(27.5,11.5,5.5,4.5,'#ffb766'); $c.Ell(18.5,20,7,7,'#3499cd'); $c.Ell(17.5,18.5,4,4,'#6cc0ea') }
 langchain={ param($c) Add-Link $c 12 15 '#7fe0cb' '#2f9e8f'; Add-Link $c 22 8 '#4fc0ae' '#1f7468'; $c.Rect(22,17,3,4,'#7fe0cb') }
 llm={ param($c) $c.Rect(13,5,22,18,'#7a68dc'); $c.Rect(12,7,24,14,'#7a68dc'); $c.Rect(14,5,20,2,'#a99bf5'); $c.Poly(@(16,22,23,22,16,28),'#7a68dc'); $c.Poly(@(24,6,26,12,32,14,26,16,24,22,22,16,16,14,22,12),'#ffffff'); $c.Rect(31,8,1,3,'#ffe08a'); $c.Rect(30,9,3,1,'#ffe08a') }
 fastapi={ param($c) $c.Ell(24,16,12,12,'#009688'); $c.Ell(23,14.5,9.5,9,'#12aa9a'); $c.Poly(@(27,6,17,18,23,18,21,27,31,14,25,14),'#ffffff') }
 postgresql={ param($c) foreach ($q in @(17.5,'#4a86b8'),@(30.5,'#3d76a6')) { $c.Ell($q[0],13,5.5,8,'#28547a'); $c.Ell($q[0],13,3.5,6,$q[1]) }; $c.Ell(24,13,8,9,'#5b97c9'); $c.Rect(21,17,6,9,'#5b97c9'); $c.Rect(25,18,2,8,'#3d76a6'); $c.Rect(23,25,8,3,'#5b97c9'); $c.Rect(29,23,2,3,'#5b97c9'); $c.Rect(18,18,2,4,$white); $c.Rect(28,18,2,4,$white); $c.Rect(19,11,2,3,$ink); $c.Rect(27,11,2,3,$ink); $c.Rect(20,5,5,1,'#9cc9ec') }
 mysql={ param($c) $c.Poly(@(22,10,26,4,28,9),'#2f6f95'); $c.Poly(@(14,24,15,17,18,12,24,8,30,8,34,12,36,14,36,16,32,16,26,16,22,18,19,23,17,26),'#4f9cc4'); $c.Poly(@(34,14,36,15,32,16,26,16,22,18,19,21,23,15,28,13),'#c4e5f4'); $c.Poly(@(12,24,16,22,21,28,17,26,14,28),'#4f9cc4'); $c.Poly(@(25,15,29,15,25,22),'#2f6f95'); $c.Rect(31,11,2,2,$ink); $c.Rect(22,9,6,1,'#8fcbe6') }
 mongodb={ param($c) $c.Poly(@(24,4,32,11,34,16,31,22,24,27,17,22,14,16,16,11),'#4faa41'); $c.Poly(@(24,4,32,11,34,16,31,22,24,27),'#3a8531'); $c.Rect(18,11,2,7,'#8fd67f'); $c.Rect(23,10,2,18,'#d9efcf') }
 aws={ param($c) $c.Rect(12,5,24,22,'#2b3a4f'); $c.Rect(12,5,24,1,'#4a5f7c'); $c.Rect(12,26,24,1,'#1a2533'); $c.PT(16,9,'AWS',1,'#ffffff'); $c.Line(15,19,19,21,2,'#ff9900'); $c.Line(19,21,28,21,2,'#ff9900'); $c.Line(28,21,31,19,2,'#ff9900'); $c.Rect(29,18,4,1,'#ff9900'); $c.Rect(32,18,1,4,'#ff9900') }
 kubernetes={ param($c) $c.Poly(@(24,4,33,8,36,18,30,28,18,28,12,18,15,8),'#326ce5'); $c.Poly(@(24,4,33,8,24,9,15,8),'#6d98f2'); $c.Ell(24,16.5,8,8,'#ffffff'); $c.Ell(24,16.5,6,6,'#326ce5'); $c.Rect(23,7,2,19,'#ffffff'); $c.Rect(14,16,20,2,'#ffffff'); $c.Line(18,11,30,23,1,'#ffffff'); $c.Line(30,10,18,22,1,'#ffffff'); $c.Ell(24,17,2.6,2.6,'#ffffff'); $c.Rect(23,16,2,2,'#326ce5') }
 docker={ param($c) foreach ($q in @(14,12),@(18,12),@(22,12),@(26,12),@(18,8),@(22,8),@(26,8),@(26,4)) { $c.Rect($q[0],$q[1],3,3,'#7cc4f7'); $c.Rect($q[0],$q[1]+2,3,1,'#4aa5e8') }; $c.Poly(@(12,16,31,16,32,12,34,12,34,15,36,16,34,19,31,25,26,28,18,28,14,25),'#2496ed'); $c.Rect(12,16,19,1,'#7cc4f7'); $c.Rect(17,20,2,2,'#ffffff'); $c.Line(15,24,23,25,1,'#1467ad') }
}
$names=@{python='Python';go='Go';java='Java';c='C';typescript='TypeScript';pytorch='PyTorch';sklearn='scikit-learn';numpy='NumPy';langchain='LangChain';llm='LLM APIs';fastapi='FastAPI';react='React';postgresql='PostgreSQL';mysql='MySQL';mongodb='MongoDB';aws='AWS';kubernetes='Kubernetes';docker='Docker';git='Git'}
$tile=30; $step=50; $block=62
$groups=@(@(0,0,'Languages',$R,@('python','go','typescript','c','java')),@(1,0,'Frameworks',150,@('pytorch','fastapi','langchain')),@(1,3,'Libraries',$R,@('react','sklearn','numpy')),@(2,0,'Databases',150,@('postgresql','mysql','mongodb')),@(2,3,'Tools',$R,@('docker','git','kubernetes')),@(3,0,'Cloud and APIs',150,@('aws','llm')))
$H=$bar+$pad+4*$block; $c=New-Pane $H 'skills.py'; $e=New-Px 320 $H; $all=@($groups | ForEach-Object { $_[4] }); $turn=.6*$all.Count; $lit=''; $say=''; $i=0
foreach ($g in $groups) { $gx=$L+$g[1]*$step; $gy=$bar+$pad+$g[0]*$block; $c.PT($gx,$gy,$g[2],1,'#ffcf7a'); $rx=$gx+[Px]::PW($g[2],1)+5; $c.Rect($rx,$gy+4,$g[3]-$rx,1,'#22385f'); $n=0
  foreach ($id in $g[4]) { $x=$gx+$n*$step; $y=$gy+12; $c.Rect($x+1,$y,$tile-2,$tile,$edge); $c.Rect($x,$y+1,$tile,$tile-2,$edge); $c.Grad($x+1,$y+1,$tile-2,$tile-2,$fill)
    $p=New-Px 48 34; & $icons[$id] $p; $p.Outline($ink); $q=$p.Box(); $iw=$q[1]-$q[0]+1; $ih=$q[3]-$q[2]+1; Test-Fit $iw 27 $id; Test-Fit $ih 26 $id; $e.Blit($p,$x+[int][math]::Floor(($tile-$iw)/2)-$q[0],$y+[int][math]::Floor(($tile-$ih)/2)-$q[2])
    $text=$names[$id]; $tw=[Px]::PW($text,1); $nx=$x+[int][math]::Floor(($tile-$tw)/2); $e.PT($nx,$y+$tile+3,$text,1,'#e2f3f8'); $t=New-Px $tw 9; $t.PT(0,0,$text,1,'#ffcf7a'); $when=Get-Delay $turn $all.Count $i
    $lit+="<g class=`"on`" $when><path fill=`"#ffcf7a`" d=`"M$($x+1) ${y}h28v30h-28zM$x $($y+1)h30v28h-30z`"/><path fill=`"#2b4a80`" d=`"M$($x+1) $($y+1)h28v28h-28z`"/></g>"
    $watch=Get-Text ($L+3*$step) ($bar+$pad+3*$block+12+$tile+3) ('tool = "{0}"' -f $text); $say+="<g class=`"on`" $when><g transform=`"translate($nx $($y+$tile+3))`">$($t.Svg())</g>$watch</g>"; $n++; $i++ } }
# the loop itself fills the last three columns, exactly as tall as a tile
$gx=$L+3*$step; $gy=$bar+$pad+3*$block; $c.PT($gx,$gy,'The loop',1,'#ffcf7a'); $rx=$gx+[Px]::PW('The loop',1)+5; $c.Rect($rx,$gy+4,$R-$rx,1,'#22385f'); $y=$gy+12; $c.Rect($gx,$y,130,$tile,'#080e1f'); $c.Frame($gx,$y,130,$tile,$edge); $e.Code($gx+8,$y+5,'for tool in skills:'); $e.Code($gx+8,$y+17,'    tool.light_up()')
$skillsAlt='Skills. Languages: Python, Go, TypeScript, C, Java. Frameworks: PyTorch, FastAPI, LangChain. Libraries: React, scikit-learn, NumPy. Databases: PostgreSQL, MySQL, MongoDB. Tools: Docker, Git, Kubernetes. Cloud and APIs: AWS, LLM APIs.'
$dot=Add-Running $e; Save-Svg '3-skills' $H $skillsAlt ($c.Svg()+$lit+(Get-Bar ($gx+1) ($y+17) 128 '')+$e.Svg()+$say+$dot) @{ on=Get-Turn 'on' $turn $all.Count }

# ---------- 4. projects: a locked chest that opens once you email ----------
$lines='# Many of my projects are','# private. Feel free to','# reach out for access.','try:','    chest.open()','except PermissionError:','    email("Heming")','    chest.unlock()'
$sw=124; $sh2=76; $H=$bar+$pad+96+$pad; $y=$bar+$pad+2; $c=New-Pane $H 'projects.py'; $e=New-Px 320 $H; Add-Code $e $L $y $lines 172; $sx=$R-$sw; $sy=$bar+$pad
$n=New-Px 296 84; $n.Grad(0,0,296,84,@('#111a37','#17224a','#1d2a55')); foreach ($q in @(8,3,30,3,20,26),@(96,3,124,3,106,30)) { $n.Poly($q,'#1a2850'); $n.Line($q[0],$q[1],$q[4],$q[5],1,'#25366a') }
$m=New-Px 296 84; $m.Hill(66,1.2,27,.8,9,1,4,@('#f4f7fb','#d5e2f0','#b0c6de','#8fabca','#7893b8')); $n.Blit($m,0,0); $n.Ell(70,75.5,40,3,'#7d8fb0')
$n.Rect(93,40,22,31,$ink); $n.Grad(94,41,20,29,@('#f3e6c2','#e2d0a0','#cdb780')); foreach ($q in 38,68) { $n.Rect(90,$q-1,28,6,$ink); $n.Rect(91,$q,26,4,'#e9d8ab'); $n.Rect(91,$q,26,1,'#fff7df'); $n.Rect(91,$q+3,26,1,'#a98d57'); $n.Rect(115,$q,2,4,'#8a5c38') }; foreach ($q in 47,51,55,59) { $n.Rect(98,$q,13-($q%3)*2,1,'#8d7a50') }
$n.Rect(24,54,3,3,$gold); $n.Rect(22,57,8,1,$ink); $n.Rect(19,58,14,20,$ink); $n.Rect(20,58,12,3,'#8aa5bd'); $n.Grad(21,62,10,12,@('#c9822f','#f0a93c','#ffd76e')); $n.Ell(26,69,2.6,4,'#fff3b8'); $n.Rect(23,62,1,12,$ink); $n.Rect(28,62,1,12,$ink); $n.Rect(20,75,12,2,'#5f7690'); $n.Rect(24,53,3,1,$ink)
$wood='#a8734a','#8a5a3a','#5a3a28'
function Add-Chest($s) { $s.Rect(41,51,50,25,$ink); $s.Grad(42,52,48,23,$wood); foreach ($y in 59,66) { $s.Rect(42,$y,48,1,'#4a2f20') }; $s.Rect(42,52,48,2,$gold); $s.Rect(42,52,48,1,'#fff0c9'); foreach ($x in 45,82) { $s.Rect($x,52,5,23,$gold); $s.Rect($x,52,1,23,'#ffe9b0'); $s.Rect($x+4,53,1,22,'#94713a') }; $s.Rect(60,50,12,13,$ink); $s.Rect(61,51,10,11,'#e9c97e'); $s.Rect(61,51,10,1,'#fff2cc'); $s.Rect(70,52,1,10,'#a9853f'); $s.Rect(65,54,2,5,$ink); $s.Rect(64,54,4,2,$ink) }
$op=New-Px 296 84; $op.Rect(43,28,46,18,$ink); $op.Rect(46,26,40,2,$ink); $op.Grad(44,29,44,16,@('#a8734a','#7c5236','#4c3122')); $op.Rect(47,27,38,2,'#d9a679'); $op.Grad(48,33,36,12,@('#3a2419','#5e3a22','#a8662c')); foreach ($x in 44,83) { $op.Rect($x,28,5,17,$gold); $op.Rect($x,28,1,17,'#ffe9b0'); $op.Rect($x+4,28,1,17,'#94713a') }
$op.Rect(43,45,46,7,$ink); $op.Grad(45,46,42,6,@('#fff3b8','#ffd76e','#ffb03a')); foreach ($q in 50,57,63,71,78) { $op.Rect($q,44,5,3,'#ffe08a'); $op.Rect($q+1,43,3,1,'#fff8d8') }; Add-Chest $op
$cl=New-Px 296 84; $cl.Rect(41,39,50,13,$ink); $cl.Rect(43,37,46,2,$ink); $cl.Grad(42,40,48,11,@('#b98256','#a8734a','#7c5236')); $cl.Rect(44,38,44,2,'#d9a679'); foreach ($x in 45,82) { $cl.Rect($x,38,5,13,$gold); $cl.Rect($x,38,1,13,'#ffe9b0'); $cl.Rect($x+4,39,1,12,'#94713a') }; $cl.Rect(42,50,48,1,$ink); Add-Chest $cl
$gw=New-Px 296 84; $gw.Glow(66,44,40,34,'#ffd76e',.42,6); $gw=$gw.Svg()+(Get-Spark @(@(50,20,2),@(82,17,2),@(66,12,1),@(95,28,1),@(38,33,1)) '#fff0c0')
$no=New-Px 13 13; $no.Rect(2,0,9,13,$ink); $no.Rect(0,2,13,9,$ink); $no.Rect(1,1,11,11,$ink); $no.Rect(2,1,9,11,'#e5484d'); $no.Rect(1,2,11,9,'#e5484d'); $no.Rect(2,1,9,1,'#ff8d8d'); $no.Rect(6,3,2,4,'#ffffff'); $no.Rect(6,8,2,2,'#ffffff')
$ev=New-Px 20 14; $ev.Rect(0,0,20,14,$ink); $ev.Grad(1,1,18,12,@('#ffffff','#f2ecdf','#dccfb8')); $ev.Line(1,1,9,8,1,'#a58d6c'); $ev.Line(18,1,10,8,1,'#a58d6c'); $ev.Rect(9,6,3,3,'#c8202f')
$act=@{ hl=Get-Moves 'hl' 12 @(0,25,50,75) @(0,1,2,3) 3
 shut='@keyframes shut{0%{opacity:1}75%,100%{opacity:0}}.shut{opacity:0;animation:shut 12s step-end infinite}'
 ajar='@keyframes ajar{0%{opacity:0}75%,100%{opacity:1}}.ajar{animation:ajar 12s step-end infinite}'
 rattle='@keyframes rattle{0%,7%,13%,19%,100%{transform:none}4%,10%,16%{transform:translateX(-1px)}5.5%,11.5%,17.5%{transform:translateX(1px)}}.rattle{animation:rattle 12s step-end infinite}'
 oops='@keyframes oops{0%{opacity:0}26%{opacity:1}50%,100%{opacity:0}}.oops{opacity:0;animation:oops 12s step-end infinite}'
 fly='@keyframes fly{0%,51%{opacity:0;transform:none}52%{opacity:1;transform:none}68%{opacity:1;transform:translateY(-34px)}73%,100%{opacity:0;transform:translateY(-38px)}}.fly{opacity:0;animation:fly 12s steps(20) infinite}' }
$bt=New-Px $sw 16; $text='Email for access'; $tw=[Px]::PW($text,1); $tx=[int](($sw-$tw-9)/2); $bt.Rect(0,0,$sw,16,$ink); $bt.Rect(1,1,$sw-2,14,'#ffe9b0'); $bt.Rect(2,2,$sw-3,13,'#b98a3c'); $bt.Rect(2,2,$sw-4,12,'#e6bd6a'); $bt.PT($tx,4,$text,1,'#3a2710'); $ar=New-Px $sw 16; $ar.PT($tx+$tw+5,4,'>',1,'#3a2710')
$fr=New-Px $sw $sh2; $fr.Frame(0,0,$sw,$sh2,$edge)
$body=$c.Svg()+(Get-Bar 1 ($y+4*$row) ($sx-5) 'hl')+$e.Svg()+"<clipPath id=`"box`"><path d=`"M0 0h${sw}v${sh2}h-${sw}z`"/></clipPath><g transform=`"translate($sx $sy)`"><g clip-path=`"url(#box)`"><g transform=`"translate(-4 -6)`">$($n.Svg())<g class=`"ajar`"><g class=`"pulse`">$gw</g>$($op.Svg())</g><g class=`"shut`"><g class=`"rattle`">$($cl.Svg())</g></g><g transform=`"translate(60 18)`"><g class=`"oops`">$($no.Svg())</g></g><g transform=`"translate(56 66)`"><g class=`"fly`">$($ev.Svg())</g></g></g></g>$($fr.Svg())<g transform=`"translate(0 80)`">$($bt.Svg())<g class=`"nudge`">$($ar.Svg())</g></g></g>"
$body+="<g class=`"shut`">$(Get-Text ($R-77) 9 'locked = True')</g><g class=`"ajar`">$(Get-Text ($R-83) 9 'locked = False')</g>"
$projectsAlt="Projects. Many of my projects are private. Feel free to reach out for access."
Save-Svg '4-projects' $H $projectsAlt $body $act

# ---------- 5. contact: a wooden sign ----------
$H=$bar+$pad+32+$pad; $c=New-Pane $H 'contact.py'; $e=New-Px 320 $H; $sw=$R-$L; $y=$bar+$pad
$p=New-Px $sw 32; $p.Rect(0,0,$sw,32,$ink); $p.Grad(1,1,$sw-2,30,@('#7a4f34','#6a432c','#573625')); $p.Rect(1,1,$sw-2,1,'#a87449'); foreach ($q in 11,21) { $p.Rect(1,$q,$sw-2,1,'#472b1d'); $p.Rect(1,$q+1,$sw-2,1,'#84583b') }; for ($x=9;$x -lt $sw-10;$x+=37) { $p.Rect($x,6+($x%19),9,1,'#8d6042'); $p.Rect($x+14,25-($x%7),6,1,'#4c2f20') }; $e.Blit($p,$L,$y)
$ex=$L+7; $e.Rect($ex,$y+8,22,16,$ink); $e.Grad($ex+1,$y+9,20,14,@('#ffffff','#f2ecdf','#dccfb8')); $e.Line($ex+1,$y+9,$ex+10,$y+17,1,'#a58d6c'); $e.Line($ex+20,$y+9,$ex+11,$y+17,1,'#a58d6c'); $e.Line($ex+1,$y+22,$ex+7,$y+16,1,'#c4b08f'); $e.Line($ex+20,$y+22,$ex+14,$y+16,1,'#c4b08f'); $e.Ell($ex+11,$y+17,2.6,2.6,'#c8202f')
$mail='hemingy@berkeley.edu'; $tw=[Px]::PW($mail,2); Test-Fit $tw 216 $mail; $bx=$R-7-18; $mx=[int](($ex+22+$bx-$tw)/2); $t=New-Px 320 $H; $t.PT($mx,$y+10,$mail,2,'#2a170d'); $q=New-Px 320 $H; $q.PT($mx,$y+8,$mail,2,'#ffffff'); $t.Blit($q,0,0); $t.Outline('#2a170d'); $e.Blit($t,0,0)
$e.Rect($bx,$y+7,18,18,$ink); $e.Rect($bx+1,$y+8,16,16,'#ffe9b0'); $e.Rect($bx+2,$y+9,15,15,'#b98a3c'); $e.Rect($bx+2,$y+9,14,14,'#e6bd6a'); $ar=New-Px 320 $H; for ($i=0;$i -lt 11;$i++) { $ar.Rect($bx+6+[math]::Min($i,10-$i),$y+11+$i,2,1,'#3a2710') }
$e.Code($R-83,9,'say_hi(Heming)')
$contactAlt="Contact. Email Heming Yang: $mail"
Save-Svg '5-contact' $H $contactAlt ($c.Svg()+$e.Svg()+"<g class=`"nudge`">$($ar.Svg())</g>")

# ---------- 6. campfire: the three frames of the fire, and everyone around it ----------
$top=88; $H=106; $c=New-Px 320 $H; $c.Cave(646,104,648,566)
$c.Halo(160,74,140,86,@('#33203f','#4a2a40','#6b3a3c'),$false); $bk=New-Px 320 $H; foreach ($q in @(48,6,78,2,66,30),@(96,18,118,8,112,44),@(226,4,262,10,240,28),@(262,30,284,22,276,52),@(128,0,152,0,138,16)) { $bk.Poly($q,'#ffffff0b') }; $c2=$bk.Svg()
$c.Prism(17,64,7,22,-2,$true); $c.Prism(25,66,9,34,2,$true); $c.Prism(36,66,6,16,3,$true); $c.Prism(282,66,6,17,-3,$false); $c.Prism(289,66,9,31,-1,$false); $c.Prism(299,64,6,20,2,$false)
$f=New-Px 320 $H; $f.Hill(60,1.6,41,.9,13,.8,4.6,@('#dbe7f3','#b9cee4','#93b0d0','#7090b8','#53719c','#3d5980','#2d4569','#24385a')); $f.Ell(29,65,20,2.6,'#dbe7f3'); $f.Ell(294,65,19,2.6,'#dbe7f3'); $f.Halo(160,76,112,14,@('#a99db4','#c9a9a4','#e6bd97','#ffd79c'),$true)
foreach ($q in @(80,76.5,20,2.2),@(106,77,22,2.4),@(222,79.5,34,3.2),@(255,81.5,14,1.8)) { $f.Ell($q[0],$q[1],$q[2],$q[3],'#6d7499') }
$g=New-Px 320 $H; $g.Halo(160,70,62,50,@('#8a4a3a','#b0643a'),$false)
$lg=New-Px 320 $H; $lg.Line(145,84,175,78,4,'#6b4430'); $lg.Line(145,78,175,84,4,'#8a5a3a'); $lg.Line(146,77,174,83,1,'#b97c50'); $lg.Rect(143,76,4,4,'#d3a272'); $lg.Rect(174,82,4,4,'#d3a272'); $lg.Outline($ink)
$lines='while True:','    fire.draw(frames[i])','    i = (i + 1) % 3','    sleep(0.3)'; $y=$bar+$pad+2; $pane=New-Pane $top 'campfire.py'; $e=New-Px 320 $top; Add-Code $e $L $y $lines 170
$cw=38; $ch=48; $fire=''; $pick=''; $now=''; $k=0; foreach ($q in @(
 @(@(145,81,146,68,150,73,153,58,157,64,162,42,167,62,170,55,174,70,175,81),@(149,81,151,70,155,73,161,54,166,69,169,66,171,81),@(154,81,156,73,160,64,165,74,166,81)),
 @(@(145,81,147,65,151,71,156,49,160,60,164,46,168,64,172,60,175,81),@(149,81,152,68,156,70,163,57,166,70,171,81),@(154,81,157,70,162,66,165,75,166,81)),
 @(@(145,81,146,70,149,60,154,68,159,44,163,58,168,52,171,66,174,68,175,81),@(149,81,150,72,154,66,159,56,164,68,168,63,171,81),@(154,81,155,74,159,65,163,72,166,81)))) {
 $t=New-Px 320 $H; $t.Poly($q[0],'#f2602a'); $t.Poly($q[1],'#ffad38'); $t.Poly($q[2],'#fff3b8'); $when=if($k){"style=`"animation-delay:-$([math]::Round(.9-$k*.3,1))s`""}else{''}; $fire+="<g class=`"flame`" $when>$($t.Svg())</g>"
 $x=$R-$cw-(2-$k)*($cw+4); $cy=$bar+$pad; $pane.Rect($x,$cy,$cw,$ch,'#080e1f'); $pane.Frame($x,$cy,$cw,$ch,$edge); $e.Blit($t,$x+[int]($cw/2)-160,$cy+$ch-84); $e.Mono($x+3,$cy+3,"$k",1,'#9db4d3')
 $pick+="<g class=`"flame`" $when><path fill=`"#ffcf7a`" fill-rule=`"evenodd`" d=`"M$x ${cy}h${cw}v${ch}h-${cw}zM$($x+2) $($cy+2)v$($ch-4)h$($cw-4)v-$($ch-4)z`"/></g>"; $watch=Get-Text ($R-29) 9 "i = $k"; $now+="<g class=`"flame`" $when>$watch</g>"; $k++ }
$em=''; foreach ($q in @(155,-14,0),@(166,12,1.9),@(160,4,3.7),@(170,20,5.6),@(150,-22,7.8)) { $em+="<path class=`"ember`" style=`"--x:$($q[1])px;--y:-60px;animation-duration:6s;animation-delay:-$($q[2])s`" fill=`"#ffc861`" d=`"M$($q[0]) 60h1v1h-1z`"/>" }
$note='# Fan art, not affiliated with Riot Games'; $fr=New-Px 320 $H; $fr.Hill(88,1.3,23,.8,8,2,2.5,@('#56749f','#3a5480','#2a4166','#24385a')); $fr.Mono([int]((321-6*$note.Length)/2),94,$note,1,'#d5e4f2'); $fr.Corners($false); $c.Corners($false); $f.Corners($false)
$flip=$sit | ForEach-Object { $q=$_.ToCharArray(); [array]::Reverse($q); -join $q }
$body=$c.Svg()+"<g class=`"flicker`">$($g.Svg())</g>"+$c2+$f.Svg()
$body+=(Add-Sprite (Get-Sprite 'b' 2 .5 1) 90 78 'breathe' .4)+(Add-Sprite (Get-Sprite 'r' 2 .5 1 $true) 116 79 'breathe' 1.7)+(Add-Sprite (Get-Sprite 'o' -2 -.5 -1) 214 82 'breathe' 1.1)+(Add-Sprite (Get-Sprite 't' -1 -.5 -1) 246 83 'breathe' 2.2)
$body+=$lg.Svg()+"<g>$fire</g>"+$em+"<g transform=`"translate(119 75)`"><g class=`"breathe`">$(Get-Cat $curl $tabby 0)</g></g><g transform=`"translate(183 73)`">$(Get-Cat $flip $russian -1)</g>"+$fr.Svg()
$denAlt='A poro family and their two tiny cats warm up around a campfire, next to the code that draws its three frames. Fan art inspired by League of Legends. Not affiliated with or endorsed by Riot Games.'
Save-Svg '6-campfire' ($top+$H) $denAlt ($pane.Svg()+(Get-Bar 1 ($y+$row) 172 '')+$e.Svg()+"<g>$pick</g><g>$now</g><g transform=`"translate(0 $top)`">$body<path fill=`"$edge`" d=`"M0 0h320v1H0z`"/></g>")

# ---------- README ----------
function Get-Img($n,$alt) { "<img src=`"assets/$n.svg`" width=`"100%`" align=`"top`" alt=`"$alt`">" }
$readme=@('<!-- One picture cut into strips. tools/build-art.ps1 draws the art and writes this file. -->','<p align="center">',"<picture>$(Get-Img '1-banner' $bannerAlt)</picture>","<picture>$(Get-Img '2-about' $aboutAlt)</picture>","<picture>$(Get-Img '3-skills' $skillsAlt)</picture>",
 "<a href=`"mailto:$mail`?subject=Project%20access`">$(Get-Img '4-projects' $projectsAlt)</a>","<a href=`"mailto:$mail`">$(Get-Img '5-contact' $contactAlt)</a>","<picture>$(Get-Img '6-campfire' $denAlt)</picture>",'</p>') -join "`n"
[IO.File]::WriteAllText((Join-Path $PSScriptRoot '..\README.md'),$readme+"`n",(New-Object Text.UTF8Encoding $false))
Get-ChildItem $out -Filter *.svg | Select-Object Name, Length
