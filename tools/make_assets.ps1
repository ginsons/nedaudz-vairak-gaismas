$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing
$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$assets = Join-Path $root "assets"

function New-StarPath([float]$cx, [float]$cy, [float]$outerR, [float]$innerR) {
  $path = New-Object System.Drawing.Drawing2D.GraphicsPath
  $pts = New-Object System.Drawing.PointF[] 8
  for ($i = 0; $i -lt 8; $i++) {
    $ang = ($i * 45.0 - 90.0) * [Math]::PI / 180.0
    $r = if ($i % 2 -eq 0) { $outerR } else { $innerR }
    $pts[$i] = New-Object System.Drawing.PointF ([float]($cx + $r * [Math]::Cos($ang))), ([float]($cy + $r * [Math]::Sin($ang)))
  }
  $path.AddPolygon($pts)
  return $path
}

function Save-Icon([int]$size, [string]$outFile) {
  $bmp = New-Object System.Drawing.Bitmap $size, $size
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $g.Clear([System.Drawing.Color]::FromArgb(255, 4, 11, 7))

  $rect = New-Object System.Drawing.Rectangle 0, 0, $size, $size
  $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush $rect, ([System.Drawing.Color]::FromArgb(255, 13, 38, 24)), ([System.Drawing.Color]::FromArgb(255, 4, 11, 7)), 135
  $g.FillRectangle($bgBrush, $rect)

  # Subtle radial glow behind star
  $glowPath = New-Object System.Drawing.Drawing2D.GraphicsPath
  $gr = [float]($size * 0.42)
  $glowPath.AddEllipse([float]($size/2 - $gr), [float]($size/2 - $gr), [float]($gr*2), [float]($gr*2))
  $pgb = New-Object System.Drawing.Drawing2D.PathGradientBrush $glowPath
  $pgb.CenterColor = [System.Drawing.Color]::FromArgb(95, 163, 255, 62)
  $pgb.SurroundColors = @([System.Drawing.Color]::FromArgb(0, 4, 11, 7))
  $g.FillPath($pgb, $glowPath)

  # Subtle border
  $pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(110, 163, 255, 62)), ([Math]::Max(2, [int]($size * 0.025)))
  $m = [float]($size * 0.04)
  $g.DrawRectangle($pen, $m, $m, ($size - 2*$m), ($size - 2*$m))

  # 4-point star
  $star = New-StarPath ($size/2.0) ($size/2.0) ($size * 0.34) ($size * 0.095)
  $starBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush $rect, ([System.Drawing.Color]::FromArgb(255, 163, 255, 62)), ([System.Drawing.Color]::FromArgb(255, 77, 255, 158)), 45
  $g.FillPath($starBrush, $star)

  $dotR = [float]($size * 0.055)
  $dotBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 4, 11, 7))
  $g.FillEllipse($dotBrush, [float]($size/2 - $dotR), [float]($size/2 - $dotR), ($dotR*2), ($dotR*2))

  $bmp.Save((Join-Path $assets $outFile), [System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose(); $bmp.Dispose()
}

function Save-OgCover([string]$outFile) {
  $w = 1200; $h = 630
  $bmp = New-Object System.Drawing.Bitmap $w, $h
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

  $full = New-Object System.Drawing.Rectangle 0, 0, $w, $h
  $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush $full, ([System.Drawing.Color]::FromArgb(255, 7, 24, 15)), ([System.Drawing.Color]::FromArgb(255, 4, 11, 7)), 135
  $g.FillRectangle($bgBrush, $full)

  # Subtle grid
  $gridPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(14, 163, 255, 62)), 1
  for ($x = 0; $x -lt $w; $x += 56) { $g.DrawLine($gridPen, $x, 0, $x, $h) }
  for ($y = 0; $y -lt $h; $y += 56) { $g.DrawLine($gridPen, 0, $y, $w, $y) }

  # Ambient neon orbs
  foreach ($orb in @(@(-80, -80, 560, 72, 163, 255, 62), @(740, 220, 540, 58, 77, 255, 158))) {
    $gp = New-Object System.Drawing.Drawing2D.GraphicsPath
    $gp.AddEllipse([float]$orb[0], [float]$orb[1], [float]$orb[2], [float]$orb[2])
    $pb = New-Object System.Drawing.Drawing2D.PathGradientBrush $gp
    $pb.CenterColor = [System.Drawing.Color]::FromArgb($orb[3], $orb[4], $orb[5], $orb[6])
    $pb.SurroundColors = @([System.Drawing.Color]::FromArgb(0, 4, 11, 7))
    $g.FillPath($pb, $gp)
  }

  # Glass card container
  $cardBrush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(175, 10, 28, 18))
  $cardPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(120, 163, 255, 62)), 2.5
  $g.FillRectangle($cardBrush, 60, 60, 1080, 510)
  $g.DrawRectangle($cardPen, 60, 60, 1080, 510)

  # Top accent bar
  $barRect = New-Object System.Drawing.Rectangle 60, 60, 1080, 6
  $barBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush $barRect, ([System.Drawing.Color]::FromArgb(255, 163, 255, 62)), ([System.Drawing.Color]::FromArgb(255, 77, 255, 158)), 0
  $g.FillRectangle($barBrush, $barRect)

  # Star mark
  $star = New-StarPath 155 215 50 14
  $starBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.Rectangle 100, 160, 110, 110), ([System.Drawing.Color]::FromArgb(255, 163, 255, 62)), ([System.Drawing.Color]::FromArgb(255, 77, 255, 158)), 45
  $g.FillPath($starBrush, $star)

  # Typography (Segoe UI supports LV diacritics + Cyrillic)
  $fTitle = New-Object System.Drawing.Font "Segoe UI", 48, ([System.Drawing.FontStyle]::Bold)
  $fSub   = New-Object System.Drawing.Font "Segoe UI", 24, ([System.Drawing.FontStyle]::Bold)
  $fBody  = New-Object System.Drawing.Font "Segoe UI", 22, ([System.Drawing.FontStyle]::Regular)
  $fBody2 = New-Object System.Drawing.Font "Segoe UI", 19, ([System.Drawing.FontStyle]::Regular)
  $fUrl   = New-Object System.Drawing.Font "Segoe UI", 20, ([System.Drawing.FontStyle]::Bold)

  $bWhite = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 238, 251, 232))
  $bLime  = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 163, 255, 62))
  $bMint  = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 77, 255, 158))
  $bMuted = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 166, 196, 172))

  $g.DrawString("Nedaudz vair" + [char]0x0101 + "k gaismas", $fTitle, $bWhite, 225, 155)
  $g.DrawString("A Little More Light  " + [char]0x2022 + "  " + [char]0x041D + [char]0x0435 + [char]0x043C + [char]0x043D + [char]0x043E + [char]0x0433 + [char]0x043E + " " + [char]0x0431 + [char]0x043E + [char]0x043B + [char]0x044C + [char]0x0448 + [char]0x0435 + " " + [char]0x0441 + [char]0x0432 + [char]0x0435 + [char]0x0442 + [char]0x0430, $fSub, $bLime, 228, 240)

  $g.DrawLine((New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(70, 163, 255, 62)), 1.5), 110, 325, 1090, 325)

  $g.DrawString("9 Sen" + [char]0x0101 + "s gav" + [char]0x0113 + [char]0x0146 + "a trad" + [char]0x012B + "cijas  " + [char]0x2022 + "  8 Gar" + [char]0x012B + "g" + [char]0x0101 + "s prakses  " + [char]0x2022 + "  Ekada" + [char]0x0161 + "i 2027", $fBody, $bWhite, 110, 360)
  $g.DrawString("Ancient Fasting Traditions  " + [char]0x2022 + "  Autophagy Timeline  " + [char]0x2022 + "  Breathwork Timer", $fBody2, $bMuted, 110, 412)
  $g.DrawString("LV  /  EN  /  RU", $fUrl, $bMint, 110, 495)
  $g.DrawString("nedaudzvairakgaismas.lv", $fUrl, $bLime, 775, 495)

  $bmp.Save((Join-Path $assets $outFile), [System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose(); $bmp.Dispose()
}

Save-Icon 192 "icon-192.png"
Save-Icon 512 "icon-512.png"
Save-Icon 180 "apple-touch-icon.png"
Save-OgCover "og-cover.png"

Write-Output "Generated PNG assets successfully!"
