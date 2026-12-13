# Converts the openly licensed location photos listed in web-photos.csv (downloaded
# from Wikimedia Commons) into images/projects/<slug>-photo-<n>.jpg and writes
# web-photos-manifest.csv, which build-pages.ps1 uses to put them first in each
# project's gallery with their caption and credit.
# Usage: pwsh _build/process-web-photos.ps1 -SourceDir <folder with the downloads>
param([Parameter(Mandatory)][string]$SourceDir)

Add-Type -AssemblyName System.Drawing
$root = Split-Path $PSScriptRoot -Parent
$outDir = Join-Path $root 'images\projects'
New-Item -ItemType Directory -Force $outDir | Out-Null

$codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
$params = New-Object System.Drawing.Imaging.EncoderParameters 1
$params.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter ([System.Drawing.Imaging.Encoder]::Quality), 84L

$counts = @{}
$manifest = foreach ($row in Import-Csv (Join-Path $PSScriptRoot 'web-photos.csv')) {
  $counts[$row.slug] = 1 + [int]$counts[$row.slug]
  $name = '{0}-photo-{1}.jpg' -f $row.slug, $counts[$row.slug]
  $img = [System.Drawing.Image]::FromFile((Join-Path $SourceDir $row.source))
  $scale = [math]::Min([double]1, 1200.0 / [math]::Max($img.Width, $img.Height))
  $w = [int]($img.Width * $scale); $h = [int]($img.Height * $scale)

  $bmp = New-Object System.Drawing.Bitmap $w, $h
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = 'HighQualityBicubic'
  $g.PixelOffsetMode = 'HighQuality'
  $g.DrawImage($img, 0, 0, $w, $h)
  $bmp.Save((Join-Path $outDir $name), $codec, $params)
  $g.Dispose(); $bmp.Dispose(); $img.Dispose()

  [pscustomobject]@{
    slug = $row.slug; file = "images/projects/$name"; width = $w; height = $h
    caption = $row.caption; credit = $row.credit; license = $row.license; licenseUrl = $row.licenseUrl; page = $row.page
  }
}
$manifest | Export-Csv (Join-Path $PSScriptRoot 'web-photos-manifest.csv') -NoTypeInformation -Encoding utf8
"Processed $($manifest.Count) photos into $outDir"
