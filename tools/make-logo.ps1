# Draws the project logo: docs/logo.png, 512x512. A stitched patch with a wrench across it, on a dark tile.
#   powershell -ExecutionPolicy Bypass -File tools/make-logo.ps1
# Then tools/make-icon.ps1 makes the in-game icon from it.
param([string]$Dst = "$PSScriptRoot\..\docs\logo.png", [int]$Size = 512)
Add-Type -AssemblyName PresentationCore, PresentationFramework, WindowsBase
$W = [Windows.Media.Color]
function Brush($hex) { New-Object Windows.Media.SolidColorBrush ([Windows.Media.ColorConverter]::ConvertFromString($hex)) }
$v = New-Object Windows.Media.DrawingVisual
$g = $v.RenderOpen()
$s = $Size / 512.0
$g.PushTransform((New-Object Windows.Media.ScaleTransform($s, $s)))

# Tile: deep blue to teal.
$bg = New-Object Windows.Media.LinearGradientBrush(([Windows.Media.ColorConverter]::ConvertFromString("#0B2545")),
    ([Windows.Media.ColorConverter]::ConvertFromString("#13606B")), 45)
$g.DrawRoundedRectangle($bg, $null, (New-Object Windows.Rect(0, 0, 512, 512)), 96, 96)

# The patch: a warm gold square, slightly turned, with a dashed stitch line inside.
$g.PushTransform((New-Object Windows.Media.RotateTransform(-8, 256, 256)))
$patch = New-Object Windows.Rect(120, 120, 272, 272)
$g.DrawRoundedRectangle((Brush "#E0A43A"), (New-Object Windows.Media.Pen((Brush "#8A5A12"), 10)), $patch, 36, 36)
$stitch = New-Object Windows.Media.Pen((Brush "#FFF3D6"), 12)
$dashes = New-Object Windows.Media.DoubleCollection
$dashes.Add(1.6); $dashes.Add(1.4)
$stitch.DashStyle = New-Object Windows.Media.DashStyle -ArgumentList $dashes, 0.0
$stitch.DashCap = [Windows.Media.PenLineCap]::Round
$g.DrawRoundedRectangle($null, $stitch, (New-Object Windows.Rect(148, 148, 216, 216)), 22, 22)
$g.Pop()

# The wrench, diagonal from lower left to upper right: a handle and an open jaw.
$g.PushTransform((New-Object Windows.Media.RotateTransform(-45, 256, 256)))
$steel = New-Object Windows.Media.LinearGradientBrush(([Windows.Media.ColorConverter]::ConvertFromString("#F4F7FA")),
    ([Windows.Media.ColorConverter]::ConvertFromString("#A9B6C2")), 90)
$edge = New-Object Windows.Media.Pen((Brush "#1B2B3A"), 10)
$handle = New-Object Windows.Rect(70, 226, 300, 60)
$jaw = [Windows.Media.Geometry]::Parse("M 340,256 m -62,0 a 62,62 0 1 1 124,0 a 62,62 0 1 1 -124,0 Z")
$gap = [Windows.Media.Geometry]::Parse("M 360,228 L 420,228 L 420,284 L 360,284 Z")
$head = [Windows.Media.Geometry]::Combine($jaw, $gap, [Windows.Media.GeometryCombineMode]::Exclude, $null)
$body = [Windows.Media.Geometry]::Combine((New-Object Windows.Media.RectangleGeometry($handle, 30, 30)), $head,
    [Windows.Media.GeometryCombineMode]::Union, $null)
$g.DrawGeometry($steel, $edge, $body)
$g.Pop()

$g.Pop()
$g.Close()
$bmp = New-Object Windows.Media.Imaging.RenderTargetBitmap($Size, $Size, 96, 96, [Windows.Media.PixelFormats]::Pbgra32)
$bmp.Render($v)
$enc = New-Object Windows.Media.Imaging.PngBitmapEncoder
$enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
New-Item -ItemType Directory -Force (Split-Path $Dst) | Out-Null
$out = [IO.File]::Create($Dst)
try { $enc.Save($out) } finally { $out.Close() }
Write-Host "Wrote $Dst ($Size x $Size)"
