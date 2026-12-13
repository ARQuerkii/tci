# Makes the favicons, the Apple touch icon, the square logo used in schema markup and the
# 1200x630 social share image (og:image) from Jeff's brass globe.
#   pwsh _build/make-icons.ps1
# Needs images/tci-globe.jpg and images/tci-globe-mini.png (made by process-logo.ps1).

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$root = Split-Path $PSScriptRoot -Parent
$img = Join-Path $root 'images'

$paper = [System.Drawing.ColorTranslator]::FromHtml('#f7f6f2')
$ink = [System.Drawing.ColorTranslator]::FromHtml('#24221b')
$body = [System.Drawing.ColorTranslator]::FromHtml('#47443a')
$mute = [System.Drawing.ColorTranslator]::FromHtml('#8a8678')
$brass = [System.Drawing.ColorTranslator]::FromHtml('#928c6b')

$globe = [System.Drawing.Image]::FromFile((Join-Path $img 'tci-globe.jpg'))          # on paper
$globeCut = [System.Drawing.Image]::FromFile((Join-Path $img 'tci-globe-mini.png'))  # transparent

function New-Canvas($w, $h, $bg) {
  $bmp = [System.Drawing.Bitmap]::new($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = 'HighQualityBicubic'
  $g.SmoothingMode = 'AntiAlias'
  $g.PixelOffsetMode = 'HighQuality'
  $g.TextRenderingHint = 'AntiAliasGridFit'
  if ($bg) { $g.Clear($bg) } else { $g.Clear([System.Drawing.Color]::Transparent) }
  , @($bmp, $g)
}
# Draw an image scaled to fit a box, centred in it
function Add-Fit($g, $src, $x, $y, $w, $h) {
  $s = [math]::Min([double]$w / $src.Width, [double]$h / $src.Height)
  $dw = [int]($src.Width * $s); $dh = [int]($src.Height * $s)
  $attr = [System.Drawing.Imaging.ImageAttributes]::new()
  $attr.SetWrapMode('TileFlipXY')   # no grey fringe at the edges when scaling
  $g.DrawImage($src, [System.Drawing.Rectangle]::new($x + [int](($w - $dw) / 2), $y + [int](($h - $dh) / 2), $dw, $dh), 0, 0, $src.Width, $src.Height, 'Pixel', $attr)
}
function Save-Jpeg($bmp, $path, $q) {
  $codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object MimeType -eq 'image/jpeg'
  $p = [System.Drawing.Imaging.EncoderParameters]::new(1)
  $p.Param[0] = [System.Drawing.Imaging.EncoderParameter]::new([System.Drawing.Imaging.Encoder]::Quality, [long]$q)
  $bmp.Save($path, $codec, $p)
}

# Favicons (transparent) and touch / schema icons (on paper)
# Browser-tab icon: the full globe artwork is too fine to read at 16px (its thin, pale lines
# vanish on dark or coloured tabs), so the tab icon is a simplified mark: a brass globe ring
# and "tci" on a dark disc. Drawn 8x larger, then reduced, for clean edges.
$tabFont = @('Segoe UI', 'Tahoma') | Where-Object { [System.Drawing.Text.InstalledFontCollection]::new().Families.Name -contains $_ } | Select-Object -First 1
$tabBrass = [System.Drawing.ColorTranslator]::FromHtml('#b5ab7e')
function New-TabIcon($n) {
  $S = $n * 8; $u = $S / 64.0
  $big = [System.Drawing.Bitmap]::new($S, $S); $g = [System.Drawing.Graphics]::FromImage($big)
  $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAlias'; $g.Clear([System.Drawing.Color]::Transparent)
  $g.FillEllipse([System.Drawing.SolidBrush]::new($ink), 0, 0, $S - 1, $S - 1)
  $g.DrawEllipse([System.Drawing.Pen]::new($tabBrass, 3.2 * $u), 7 * $u, 13 * $u, 50 * $u, 38 * $u)
  $f = [System.Drawing.Font]::new($tabFont, 25 * $u, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
  $sf = [System.Drawing.StringFormat]::new(); $sf.Alignment = 'Center'; $sf.LineAlignment = 'Center'
  $g.DrawString('tci', $f, [System.Drawing.SolidBrush]::new($tabBrass), [System.Drawing.RectangleF]::new(0, -1.5 * $u, $S, $S), $sf)
  $g.Dispose()
  $small = [System.Drawing.Bitmap]::new($n, $n); $g2 = [System.Drawing.Graphics]::FromImage($small)
  $g2.InterpolationMode = 'HighQualityBicubic'; $g2.PixelOffsetMode = 'HighQuality'
  $g2.DrawImage($big, 0, 0, $n, $n); $g2.Dispose(); $big.Dispose()
  $small
}
$sizes = @{}
foreach ($n in 16, 32, 48) {
  $bmp = New-TabIcon $n
  $file = Join-Path $img "favicon-$n.png"
  $bmp.Save($file, [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
  $sizes[$n] = $file
}
foreach ($spec in @(@{ n = 180; pad = 14; file = 'apple-touch-icon.png' }, @{ n = 512; pad = 40; file = 'icon-512.png' })) {
  $c = New-Canvas $spec.n $spec.n $paper
  Add-Fit $c[1] $globe $spec.pad $spec.pad ($spec.n - 2 * $spec.pad) ($spec.n - 2 * $spec.pad)
  $c[0].Save((Join-Path $img $spec.file), [System.Drawing.Imaging.ImageFormat]::Png); $c[1].Dispose(); $c[0].Dispose()
}

# favicon.ico at the site root (browsers ask for it even without a link tag): PNG-in-ICO
$pngs = 16, 32, 48 | ForEach-Object { , [System.IO.File]::ReadAllBytes($sizes[$_]) }
$ms = [System.IO.MemoryStream]::new(); $bw = [System.IO.BinaryWriter]::new($ms)
$bw.Write([uint16]0); $bw.Write([uint16]1); $bw.Write([uint16]3)
$offset = 6 + 16 * 3
$i = 0
foreach ($n in 16, 32, 48) {
  $bw.Write([byte]$n); $bw.Write([byte]$n); $bw.Write([byte]0); $bw.Write([byte]0)
  $bw.Write([uint16]1); $bw.Write([uint16]32); $bw.Write([uint32]$pngs[$i].Length); $bw.Write([uint32]$offset)
  $offset += $pngs[$i].Length; $i++
}
foreach ($b in $pngs) { $bw.Write($b) }
$bw.Flush(); [System.IO.File]::WriteAllBytes((Join-Path $root 'favicon.ico'), $ms.ToArray())
foreach ($n in 16, 48) { Remove-Item $sizes[$n] }   # only the 32px PNG is linked; the others live in the .ico

# Social share image, 1200x630
$c = New-Canvas 1200 630 $paper
$g = $c[1]
Add-Fit $g $globe 60 80 560 470
$x = 650
$serif = [System.Drawing.Font]::new('Georgia', 54, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
$serifI = [System.Drawing.Font]::new('Georgia', 27, [System.Drawing.FontStyle]::Italic, [System.Drawing.GraphicsUnit]::Pixel)
$sans = [System.Drawing.Font]::new('Tahoma', 23, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
$small = [System.Drawing.Font]::new('Tahoma', 19, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
$g.DrawString('Terrene Craft', $serif, [System.Drawing.SolidBrush]::new($ink), $x, 150)
$g.DrawString('International', $serif, [System.Drawing.SolidBrush]::new($ink), $x, 214)
$g.FillRectangle([System.Drawing.SolidBrush]::new($brass), $x + 4, 306, 48, 5)
$g.DrawString('The art of earth, across nations.', $serifI, [System.Drawing.SolidBrush]::new($body), $x, 330)
$g.DrawString("Landscape architecture and landscape`nproject management, Gold Coast", $sans, [System.Drawing.SolidBrush]::new($body), $x + 2, 392)
$g.DrawString('tci.land', $small, [System.Drawing.SolidBrush]::new($mute), $x + 3, 482)
Save-Jpeg $c[0] (Join-Path $img 'og-image.jpg') 88
$g.Dispose(); $c[0].Dispose()

# 900px globe for the hero and for the footer on phones (served via srcset)
$h900 = [int][math]::Round(900.0 * $globe.Height / $globe.Width)
$c = New-Canvas 900 $h900 $paper
Add-Fit $c[1] $globe 0 0 900 $h900
Save-Jpeg $c[0] (Join-Path $img 'tci-globe-900.jpg') 84
$c[1].Dispose(); $c[0].Dispose()
"tci-globe-900.jpg is 900x$h900"

$globe.Dispose(); $globeCut.Dispose()
Get-ChildItem $img -File | Where-Object Name -match '^(favicon|apple-touch|icon-512|og-image|tci-globe-900)' | ForEach-Object { '{0,-22} {1,6:N1} KB' -f $_.Name, ($_.Length / 1KB) }
'{0,-22} {1,6:N1} KB' -f 'favicon.ico', ((Get-Item (Join-Path $root 'favicon.ico')).Length / 1KB)
