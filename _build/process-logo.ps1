# Cuts the brass globe out of images/tci-logo.jpg (text below it left off) and
# writes the logo files the site uses:
#   images/tci-globe.jpg       hero + footer (1600 px, flattened on the paper colour)
#   images/tci-globe-mini.png  header mark (160 px, transparent)
# The render's background is an uneven light grey, so the background level is
# estimated locally and each pixel's opacity comes from how much darker it is.
# Usage: pwsh _build/process-logo.ps1
param([int]$CropBottom = 1606)

$root = Split-Path $PSScriptRoot -Parent
Add-Type -AssemblyName System.Drawing
$refs = @([System.Drawing.Bitmap].Assembly.Location, [System.Drawing.Rectangle].Assembly.Location, 'System.Runtime.InteropServices', 'System.Runtime') | Sort-Object -Unique
Add-Type -ReferencedAssemblies $refs -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class LogoKey {
  public static Bitmap Cut(Bitmap src, Rectangle crop) {
    int w = crop.Width, h = crop.Height;
    var inp = src.Clone(crop, PixelFormat.Format32bppArgb);
    var d = inp.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
    var px = new byte[w * h * 4];
    Marshal.Copy(d.Scan0, px, 0, px.Length);
    inp.UnlockBits(d);

    // Background level per 48 px block: a high percentile of luminance (brass is darker)
    const int B = 48;
    int bw = (w + B - 1) / B, bh = (h + B - 1) / B;
    var blk = new double[bw, bh];
    for (int by = 0; by < bh; by++)
      for (int bx = 0; bx < bw; bx++) {
        var hist = new int[256]; int n = 0;
        for (int y = by * B; y < Math.Min(h, by * B + B); y++)
          for (int x = bx * B; x < Math.Min(w, bx * B + B); x++) {
            int i = (y * w + x) * 4;
            hist[(px[i] + px[i + 1] + px[i + 2]) / 3]++; n++;
          }
        int target = (int)(n * 0.8), acc = 0, v = 255;
        for (int k = 0; k < 256; k++) { acc += hist[k]; if (acc >= target) { v = k; break; } }
        blk[bx, by] = v;
      }
    // Spread the brightest neighbour so blocks full of brass take the surrounding background
    var bg = new double[bw, bh];
    for (int by = 0; by < bh; by++)
      for (int bx = 0; bx < bw; bx++) {
        double m = 0;
        for (int dy = -1; dy <= 1; dy++)
          for (int dx = -1; dx <= 1; dx++) {
            int X = bx + dx, Y = by + dy;
            if (X >= 0 && Y >= 0 && X < bw && Y < bh) m = Math.Max(m, blk[X, Y]);
          }
        bg[bx, by] = m;
      }

    var outPx = new byte[w * h * 4];
    for (int y = 0; y < h; y++)
      for (int x = 0; x < w; x++) {
        // Bilinear background level at this pixel
        double fx = Math.Max(0, Math.Min(bw - 1.001, (x + 0.5) / B - 0.5));
        double fy = Math.Max(0, Math.Min(bh - 1.001, (y + 0.5) / B - 0.5));
        int x0 = (int)fx, y0 = (int)fy; double tx = fx - x0, ty = fy - y0;
        int x1 = Math.Min(bw - 1, x0 + 1), y1 = Math.Min(bh - 1, y0 + 1);
        double L0 = bg[x0, y0] * (1 - tx) + bg[x1, y0] * tx;
        double L1 = bg[x0, y1] * (1 - tx) + bg[x1, y1] * tx;
        double Lb = L0 * (1 - ty) + L1 * ty;

        int i = (y * w + x) * 4;
        double r = px[i + 2], g = px[i + 1], b = px[i];
        double L = (r + g + b) / 3;
        double a = (Lb - 7 - L) / (Lb - 7 - 75);
        a = Math.Max(0, Math.Min(1, a));
        a = Math.Pow(a, 0.55);
        if (a < 0.02) { outPx[i + 3] = 0; continue; }
        // Un-mix the background so the pixel looks the same on the page's paper colour
        double R = (r - (1 - a) * Lb) / a, G = (g - (1 - a) * Lb) / a, Bl = (b - (1 - a) * Lb) / a;
        outPx[i + 2] = (byte)Math.Max(0, Math.Min(255, R));
        outPx[i + 1] = (byte)Math.Max(0, Math.Min(255, G));
        outPx[i]     = (byte)Math.Max(0, Math.Min(255, Bl));
        outPx[i + 3] = (byte)Math.Round(a * 255);
      }

    var res = new Bitmap(w, h, PixelFormat.Format32bppArgb);
    var o = res.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
    Marshal.Copy(outPx, 0, o.Scan0, outPx.Length);
    res.UnlockBits(o);
    inp.Dispose();
    return res;
  }

  // Bounding box of pixels with real opacity, plus a margin
  public static Rectangle Bounds(Bitmap bmp, int margin) {
    int w = bmp.Width, h = bmp.Height, minX = w, minY = h, maxX = 0, maxY = 0;
    var d = bmp.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
    var px = new byte[w * h * 4];
    Marshal.Copy(d.Scan0, px, 0, px.Length);
    bmp.UnlockBits(d);
    for (int y = 0; y < h; y++)
      for (int x = 0; x < w; x++)
        if (px[(y * w + x) * 4 + 3] > 200) {
          if (x < minX) minX = x; if (x > maxX) maxX = x;
          if (y < minY) minY = y; if (y > maxY) maxY = y;
        }
    minX = Math.Max(0, minX - margin); minY = Math.Max(0, minY - margin);
    maxX = Math.Min(w - 1, maxX + margin); maxY = Math.Min(h - 1, maxY + margin);
    return new Rectangle(minX, minY, maxX - minX + 1, maxY - minY + 1);
  }

}
'@

function Resize($srcBmp, [int]$width) {
  $height = [int][math]::Round($srcBmp.Height * $width / $srcBmp.Width)
  $dst = [System.Drawing.Bitmap]::new($width, $height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($dst)
  $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'; $g.CompositingMode = 'SourceCopy'
  $ia = [System.Drawing.Imaging.ImageAttributes]::new(); $ia.SetWrapMode('TileFlipXY')
  $g.DrawImage($srcBmp, [System.Drawing.Rectangle]::new(0, 0, $width, $height), 0, 0, $srcBmp.Width, $srcBmp.Height, 'Pixel', $ia)
  $ia.Dispose(); $g.Dispose(); $dst
}

$src = [System.Drawing.Bitmap]::FromFile((Join-Path $root 'images/tci-logo.jpg'))
$cut = [LogoKey]::Cut($src, [System.Drawing.Rectangle]::new(0, 0, $src.Width, $CropBottom))
$box = [LogoKey]::Bounds($cut, 10)
$globe = $cut.Clone($box, $cut.PixelFormat)
"globe crop: $($box.X),$($box.Y) $($box.Width)x$($box.Height)"

function Save-Jpeg($bmp, $path, [int]$quality) {
  $codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object MimeType -eq 'image/jpeg'
  $ep = [System.Drawing.Imaging.EncoderParameters]::new(1)
  $ep.Param[0] = [System.Drawing.Imaging.EncoderParameter]::new([System.Drawing.Imaging.Encoder]::Quality, [long]$quality)
  $bmp.Save($path, $codec, $ep)
}
function Report($name) { $fi = Get-Item (Join-Path $root "images/$name"); $im = [System.Drawing.Image]::FromFile($fi.FullName); "{0}  {1}x{2}  {3} KB" -f $name, $im.Width, $im.Height, [int]($fi.Length / 1KB); $im.Dispose() }

# Hero + footer: flattened onto the page's paper colour (#f7f6f2) as a JPEG
$big = Resize $globe 1600
$flat = [System.Drawing.Bitmap]::new($big.Width, $big.Height)
$g = [System.Drawing.Graphics]::FromImage($flat)
$g.Clear([System.Drawing.Color]::FromArgb(247, 246, 242)); $g.DrawImage($big, 0, 0, $big.Width, $big.Height); $g.Dispose()
Save-Jpeg $flat (Join-Path $root 'images/tci-globe.jpg') 86
$flat.Dispose(); $big.Dispose(); Report 'tci-globe.jpg'

# Header mark: small transparent PNG
$mini = Resize $globe 160
$mini.Save((Join-Path $root 'images/tci-globe-mini.png'), [System.Drawing.Imaging.ImageFormat]::Png); $mini.Dispose(); Report 'tci-globe-mini.png'

$globe.Dispose(); $cut.Dispose(); $src.Dispose()
Remove-Item (Join-Path $root 'images/tci-globe.png') -ErrorAction SilentlyContinue