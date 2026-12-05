param(
    [string]$Root = (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent),
    [double]$Threshold = 0.05
)
$ErrorActionPreference = "Continue"
$self = "skill-router"
$md = Join-Path $Root "$self\SKILL.md"
if (-not (Test-Path $md)) { Write-Output "找不到 $md"; exit 1 }

$text = Get-Content $md -Raw -Encoding UTF8
$issues = New-Object System.Collections.ArrayList

# ---------- 第一项：索引表与磁盘一致 ----------
$idx = $text.IndexOf("| 技能 | 产物 |")
if ($idx -lt 0) { Write-Output "缺少索引表（表头应为 | 技能 | 产物 | ...）"; exit 1 }
$section = $text.Substring($idx, ($text.IndexOf("歧义对：") - $idx))

$listed = @()
foreach ($m in [regex]::Matches($section, '(?m)^\|\s*([a-z0-9\-]+)\s*\|')) {
    $n = $m.Groups[1].Value
    if ($n -match '^[a-z]' -and $n -ne "技能") { $listed += $n }
}
$listed = @($listed | Select-Object -Unique)

foreach ($s in $listed) {
    $dir = Join-Path $Root $s
    if (-not (Test-Path $dir -PathType Container)) { [void]$issues.Add("表里有、目录不存在：$s"); continue }
    if (-not (Test-Path (Join-Path $dir "SKILL.md"))) { [void]$issues.Add("$s：缺 SKILL.md"); continue }
    if (-not (Test-Path (Join-Path $dir "scripts\check.ps1"))) { [void]$issues.Add("$s：缺 scripts\check.ps1") }
    $body = Get-Content (Join-Path $dir "SKILL.md") -Raw -Encoding UTF8
    if ($body -notmatch '(?m)^## 边界') { [void]$issues.Add("$s：缺 ## 边界") }
}

$onDisk = @(Get-ChildItem $Root -Directory | Where-Object { $_.Name -notmatch '^_' } | Select-Object -ExpandProperty Name)
foreach ($d in $onDisk) { if ($listed -notcontains $d) { [void]$issues.Add("磁盘有、表里没有：$d") } }

# ---------- 第二项：歧义对覆盖 ----------
$pairStart = $text.IndexOf("| 歧义对 |")
$pairs = @{}
if ($pairStart -ge 0) {
    $pairSection = $text.Substring($pairStart)
    foreach ($m in [regex]::Matches($pairSection, '(?m)^\|\s*([a-z0-9\-]+)\s*×\s*([a-z0-9\-]+)\s*\|')) {
        $a = $m.Groups[1].Value; $b = $m.Groups[2].Value
        if ($listed -notcontains $a) { [void]$issues.Add("歧义对引用了未登记技能：$a") }
        if ($listed -notcontains $b) { [void]$issues.Add("歧义对引用了未登记技能：$b") }
        $pairs["$a|$b"] = $true
        $pairs["$b|$a"] = $true
    }
} else {
    Write-Output "警告：未找到歧义对表，跳过覆盖检查。"
}

function Bigrams([string]$s) {
    $s = ($s -replace '[^\u4e00-\u9fa5A-Za-z0-9]', '')
    $set = @{}
    for ($i = 0; $i -lt $s.Length - 1; $i++) { $set[$s.Substring($i, 2)] = $true }
    return $set
}

$desc = @{}
foreach ($s in $listed) {
    $p = Join-Path $Root "$s\SKILL.md"
    if (-not (Test-Path $p)) { continue }
    $t = Get-Content $p -Raw -Encoding UTF8
    if ($t -match "(?s)description:\s*['""](.+?)['""]\s*\r?\n") { $desc[$s] = $Matches[1] } else { $desc[$s] = "" }
}

$missing = @()
$names = @($desc.Keys | Sort-Object)
for ($i = 0; $i -lt $names.Count; $i++) {
    for ($j = $i + 1; $j -lt $names.Count; $j++) {
        $a = Bigrams $desc[$names[$i]]
        $b = Bigrams $desc[$names[$j]]
        $inter = 0
        foreach ($k in $a.Keys) { if ($b.ContainsKey($k)) { $inter++ } }
        $union = $a.Count + $b.Count - $inter
        if ($union -le 0) { continue }
        $jac = [Math]::Round($inter / $union, 3)
        if ($jac -ge $Threshold -and -not $pairs.ContainsKey("$($names[$i])|$($names[$j])")) {
            $missing += ("{0} × {1}  相似度 {2}" -f $names[$i], $names[$j], $jac)
        }
    }
}

Write-Output ("索引 {0} 个技能，磁盘 {1} 个；歧义对 {2} 组；阈值 {3}。" -f $listed.Count, $onDisk.Count, ([int]($pairs.Count / 2)), $Threshold)
if ($missing.Count -gt 0) {
    Write-Output "以下技能对描述相近，歧义对表里缺条目："
    $missing | Sort-Object | ForEach-Object { Write-Output "  $_" }
    [void]$issues.Add("歧义对未覆盖 $($missing.Count) 组相近技能")
}

if ($issues.Count -eq 0) { Write-Output "两项检查通过。"; exit 0 }
Write-Output "发现 $($issues.Count) 处问题："
$issues | ForEach-Object { Write-Output "  $_" }
exit 1
