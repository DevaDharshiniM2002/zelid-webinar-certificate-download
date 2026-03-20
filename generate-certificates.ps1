$ErrorActionPreference = "Stop"

Add-Type -AssemblyName System.Drawing

function New-ZelidCertJpg {
  param(
    [Parameter(Mandatory = $true)][string]$OutPath,
    [Parameter(Mandatory = $true)][string]$Name,
    [Parameter(Mandatory = $true)][string]$UserId,
    [Parameter(Mandatory = $true)][string]$Event,
    [Parameter(Mandatory = $true)][string]$Date
  )

  $w = 1600
  $h = 1131

  $bmp = New-Object System.Drawing.Bitmap($w, $h)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

  $teal = [System.Drawing.Color]::FromArgb(255, 0, 169, 157) # #00A99D
  $cyan = [System.Drawing.Color]::FromArgb(255, 0, 198, 184) # #00C6B8
  $blue = [System.Drawing.Color]::FromArgb(255, 11, 31, 58)   # #0B1F3A

  $bg = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(250, 245, 250, 255))
  $g.FillRectangle($bg, 0, 0, $w, $h)

  function Get-HexPoints([int]$cx, [int]$cy, [int]$r) {
    $pts = New-Object System.Drawing.PointF[] 6
    for ($i = 0; $i -lt 6; $i++) {
      $a = ([Math]::PI / 3) * $i + ([Math]::PI / 6)
      $pts[$i] = [System.Drawing.PointF]::new(
        $cx + [float]($r * [Math]::Cos($a)),
        $cy + [float]($r * [Math]::Sin($a))
      )
    }
    return ,$pts
  }

  $hexPen = [System.Drawing.Pen]::new([System.Drawing.Color]::FromArgb(36, 11, 31, 58), 2)
  $hexBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(16, 0, 198, 184))

  foreach ($p in @(
    @{ x = 180; y = 170; r = 110 },
    @{ x = 1460; y = 190; r = 120 },
    @{ x = 220; y = 980; r = 140 },
    @{ x = 1420; y = 980; r = 130 },
    @{ x = 1240; y = 690; r = 90 },
    @{ x = 380; y = 650; r = 80 }
  )) {
    $pts = Get-HexPoints $p.x $p.y $p.r
    $g.FillPolygon($hexBrush, $pts)
    $g.DrawPolygon($hexPen, $pts)
  }

  # Top dark header with teal gradient glow underneath
  $stripeRect = New-Object System.Drawing.Rectangle(0, 0, $w, 175)
  $stripeBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush($stripeRect, $cyan, $teal, 0.0)
  $g.FillRectangle($stripeBrush, $stripeRect)
  $g.FillRectangle([System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(230, 11, 31, 58)), $stripeRect)

  $white = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::White)
  $cyanBrush = [System.Drawing.SolidBrush]::new($cyan)
  $blueBrush = [System.Drawing.SolidBrush]::new($blue)

  # Brand mark + wordmark (simple text logo)
  $g.FillRectangle([System.Drawing.SolidBrush]::new($cyan), 78, 74, 28, 28)
  $logoFont = New-Object System.Drawing.Font("Segoe UI", 36, [System.Drawing.FontStyle]::Bold)
  $g.DrawString("ZELID ", $logoFont, $white, 120, 55)
  $g.DrawString("TECH", $logoFont, $cyanBrush, 320, 55)

  $center = New-Object System.Drawing.StringFormat
  $center.Alignment = [System.Drawing.StringAlignment]::Center
  $center.LineAlignment = [System.Drawing.StringAlignment]::Near

  $titleFont = New-Object System.Drawing.Font("Georgia", 44, [System.Drawing.FontStyle]::Bold)
  $subFont = New-Object System.Drawing.Font("Georgia", 26, [System.Drawing.FontStyle]::Regular)

  $g.DrawString("Certificate", $titleFont, $blueBrush, [System.Drawing.RectangleF]::new(0, 220, $w, 60), $center)
  $g.DrawString(
    "of achievement",
    $subFont,
    [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(170, 11, 31, 58)),
    [System.Drawing.RectangleF]::new(0, 285, $w, 40),
    $center
  )

  $nameFont = New-Object System.Drawing.Font("Georgia", 64, [System.Drawing.FontStyle]::Bold)
  $g.DrawString($Name, $nameFont, $blueBrush, [System.Drawing.RectangleF]::new(120, 385, $w - 240, 120), $center)

  $linePen = [System.Drawing.Pen]::new([System.Drawing.Color]::FromArgb(90, 0, 169, 157), 4)
  $g.DrawLine($linePen, 320, 520, $w - 320, 520)

  $bodyFont = New-Object System.Drawing.Font("Segoe UI", 22, [System.Drawing.FontStyle]::Regular)
  $bodyBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(210, 11, 31, 58))
  $nl = [Environment]::NewLine
  $body = ("In recognition of valuable contribution in the webinar ""{0}""{1}organized by Zelid Tech on {2}.{1}{1}We sincerely appreciate the dedication to empowering the community{1}through innovation and learning." -f $Event, $nl, $Date)
  $g.DrawString($body, $bodyFont, $bodyBrush, [System.Drawing.RectangleF]::new(200, 560, $w - 400, 240), $center)

  $metaFont = New-Object System.Drawing.Font("Segoe UI", 16, [System.Drawing.FontStyle]::Regular)
  $metaBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(170, 11, 31, 58))
  $g.DrawString(("USER ID: {0}" -f $UserId), $metaFont, $metaBrush, 120, 930)
  $g.DrawString(("DATE: {0}" -f $Date), $metaFont, $metaBrush, $w - 320, 930)

  # Signature area
  $sigPen = [System.Drawing.Pen]::new([System.Drawing.Color]::FromArgb(120, 11, 31, 58), 2)
  $g.DrawLine($sigPen, $w - 560, 860, $w - 220, 860)
  $sigFont = New-Object System.Drawing.Font("Segoe UI", 18, [System.Drawing.FontStyle]::Italic)
  $g.DrawString("Kiruthika M", $sigFont, $blueBrush, $w - 520, 875)
  $roleFont = New-Object System.Drawing.Font("Segoe UI", 16, [System.Drawing.FontStyle]::Regular)
  $g.DrawString("Founder and CEO", $roleFont, $metaBrush, $w - 520, 905)

  # Stamp / seal
  $stampRect = New-Object System.Drawing.Rectangle(120, 820, 260, 120)
  $stampBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush($stampRect, $teal, $cyan, 25.0)
  $g.FillEllipse($stampBrush, $stampRect)
  $stampPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(200, 255, 255, 255), 6)
  $g.DrawEllipse($stampPen, $stampRect)
  $stampFont = New-Object System.Drawing.Font("Segoe UI", 16, [System.Drawing.FontStyle]::Bold)
  $g.DrawString("ZELID TECH", $stampFont, $white, [System.Drawing.RectangleF]::new(120, 856, 260, 40), $center)
  $g.DrawString("CERTIFIED", $roleFont, $white, [System.Drawing.RectangleF]::new(120, 888, 260, 40), $center)

  # Placeholders for future dynamic generation
  $phFont = New-Object System.Drawing.Font("Consolas", 14, [System.Drawing.FontStyle]::Regular)
  $phBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(90, 11, 31, 58))
  $g.DrawString("{{NAME}}  {{EVENT}}  {{DATE}}  {{USERID}}", $phFont, $phBrush, 120, 1010)

  $bmp.Save($OutPath, [System.Drawing.Imaging.ImageFormat]::Jpeg)

  $g.Dispose()
  $bmp.Dispose()
}

$event = "AI Agents, n8n and Digital Marketing"
$date = "March 8, 2026"

$base = "d:\\namma scheme project\\certificates"
New-Item -ItemType Directory -Force -Path $base | Out-Null

New-ZelidCertJpg -OutPath (Join-Path $base "anupriya.jpg") -Name "Anupriya G" -UserId "ZWA213" -Event $event -Date $date
New-ZelidCertJpg -OutPath (Join-Path $base "deva.jpg") -Name "Deva" -UserId "ZWA214" -Event $event -Date $date

Write-Host "Generated certificates:" -ForegroundColor Green
Get-ChildItem $base -Filter *.jpg | Select-Object Name, Length

