param([Parameter(Mandatory=$true)][string]$Path)
$ErrorActionPreference = "Continue"
$lines = [IO.File]::ReadAllLines($Path)
$issues = New-Object System.Collections.ArrayList

$action = '完成|上线|修复|优化|推进|交付|重构|接入'
$inflate = '提升|降低|加快|提高|缩短'
$useless = '加强沟通|提高意识|高度重视|持续关注|不断增强'

$riskSection = $false; $riskBody = 0
foreach ($l in $lines) {
    $t = $l.Trim()
    if ($t -match '^#+\s*.*(风险|阻塞|求助|问题)') { $riskSection = $true; continue }
    if ($riskSection -and $t -match '^#') { $riskSection = $false }
    if ($riskSection -and $t) { $riskBody++ }
}

for ($i = 0; $i -lt $lines.Count; $i++) {
    $t = $lines[$i].Trim()
    if (-not $t) { continue }
    $ln = $i + 1

    if ($t -match $action) {
        $hasNum = $t -match '\d'
        $hasLink = $t -match 'https?://|`[^`]+\.\w+`|#\d+|PR|v\d+\.\d+'
        if (-not $hasNum -and -not $hasLink) {
            [void]$issues.Add("$ln 完成项无数字无链接 -> $t")
        }
    }
    if ($t -match $inflate) {
        if ($t -notmatch '\d') { [void]$issues.Add("$ln 涨跌类表述无基线数值 -> $t") }
    }
    if ($t -match $useless) { [void]$issues.Add("$ln 不可执行项 -> $t") }
}

if ($riskBody -eq 0) { [void]$issues.Add("缺少非空的风险/阻塞/求助小节") }

$body = ($lines | Where-Object { $_.Trim() }).Count
Write-Output "正文 $body 行。"
if ($issues.Count -eq 0) { Write-Output "校验通过。"; exit 0 }
Write-Output "命中 $($issues.Count) 处："
$issues | Select-Object -First 40 | ForEach-Object { Write-Output "  $_" }
exit 1
