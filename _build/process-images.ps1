# Converts the source images listed in images.csv into images/projects/<slug>-<n>.jpg.
# Rows with crop=1 are old tci.land slideshow images: their green frame and burned-in
# caption are cropped off and the result is upscaled 2x (they are only ~359x240).
param([string]$SourceDir)

Add-Type -AssemblyName System.Drawing
$root = Split-Path $PSScriptRoot -Parent
$outDir = Join-Path $root 'images\projects'
New-Item -ItemType Directory -Force $outDir | Out-Null

$codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
$params = New-Object System.Drawing.Imaging.EncoderParameters 1
$params.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter ([System.Drawing.Imaging.Encoder]::Quality), 86L

$counts = @{}
$manifest = foreach ($row in Import-Csv (Join-Path $PSScriptRoot 'images.csv')) {
  $counts[$row.slug] = 1 + [int]$counts[$row.slug]
  $name = '{0}-{1}.jpg' -f $row.slug, $counts[$row.slug]
  $img = [System.Drawing.Image]::FromFile((Join-Path $SourceDir $row.source))

  if ($row.crop -eq '1') {
    $src = New-Object System.Drawing.Rectangle 6, 6, ($img.Width - 16), 190
    $w = $src.Width * 2; $h = $src.Height * 2
  } else {
    $src = New-Object System.Drawing.Rectangle 0, 0, $img.Width, $img.Height
    $scale = [math]::Min(1, 1000 / $img.Width)
    $w = [int]($img.Width * $scale); $h = [int]($img.Height * $scale)
  }

  $bmp = New-Object System.Drawing.Bitmap $w, $h
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.Clear([System.Drawing.Color]::White)  # flattens transparent PNG plans onto white
  $g.InterpolationMode = 'HighQualityBicubic'
  $g.PixelOffsetMode = 'HighQuality'
  $g.DrawImage($img, (New-Object System.Drawing.Rectangle 0, 0, $w, $h), $src, [System.Drawing.GraphicsUnit]::Pixel)
  $bmp.Save((Join-Path $outDir $name), $codec, $params)
  $g.Dispose(); $bmp.Dispose(); $img.Dispose()

  [pscustomobject]@{ slug = $row.slug; file = "images/projects/$name"; width = $w; height = $h }
}
$manifest | Export-Csv (Join-Path $PSScriptRoot 'images-manifest.csv') -NoTypeInformation
"Processed $($manifest.Count) images into $outDir"
