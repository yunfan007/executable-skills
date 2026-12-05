param(
    [Parameter(Mandatory=$true)][string]$Tokens
)
$ErrorActionPreference = "Continue"
$json = Get-Content -LiteralPath $Tokens -Raw -Encoding UTF8 | ConvertFrom-Json

function Lin([double]$c) {
    $c = $c / 255.0
    if ($c -le 0.03928) { return $c / 12.92 }
    return [Math]::Pow((($c + 0.055) / 1.055), 2.4)
}
function Lum([string]$hex) {
    $h = $hex.TrimStart('#')
    if ($h.Length -eq 3) { $h = "$($h[0])$($h[0])$($h[1])$($h[1])$($h[2])$($h[2])" }
    $r = [Convert]::ToInt32($h.Substring(0,2),16)
    $g = [Convert]::ToInt32($h.Substring(2,2),16)
    $b = [Convert]::ToInt32($h.Substring(4,2),16)
    return 0.2126*(Lin $r) + 0.7152*(Lin $g) + 0.0722*(Lin $b)
}
function Ratio([string]$a, [string]$b) {
    $la = Lum $a; $lb = Lum $b
    $hi = [Math]::Max($la, $lb); $lo = [Math]::Min($la, $lb)
    return [Math]::Round(($hi + 0.05) / ($lo + 0.05), 2)
}

$fail = 0
$pairs = @()
if ($json.pairs) { $pairs = $json.pairs }
else { Write-Output "tokens 中缺少 pairs 数组，格式：[{fg,bg,use,size?}]"; exit 1 }

Write-Output "=== 对比度 ==="
foreach ($p in $pairs) {
    $r = Ratio $p.fg $p.bg
    $need = switch ($p.use) {
        "body"  { 4.5 }
        "large" { 3.0 }
        "graphic" { 3.0 }
        default { 4.5 }
    }
    $ok = $r -ge $need
    if (-not $ok) { $fail = 1 }
    Write-Output ("  {0} on {1}  {2}:1  需 {3}:1  {4}" -f $p.fg, $p.bg, $r, $need, $(if($ok){"通过"}else{"不达标"}))
}

$spacingOk = @(2,4,8,12,16,24,32,48,64)
if ($json.spacing) {
    Write-Output "=== 间距刻度 ==="
    foreach ($s in $json.spacing) {
        if ($spacingOk -notcontains [int]$s) { Write-Output "  偏离刻度：$s"; $fail = 1 }
    }
}
$fontOk = @(11,12,13,14,15,16,18,20,24,32)
if ($json.fontSize) {
    Write-Output "=== 字号阶梯 ==="
    foreach ($f in $json.fontSize) {
        if ($fontOk -notcontains [int]$f) { Write-Output "  阶梯外字号：$f"; $fail = 1 }
    }
}

if ($fail -eq 0) { Write-Output "全部通过。" } else { Write-Output "存在不达标项。" }
exit $fail
