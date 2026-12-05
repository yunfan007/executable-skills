param([Parameter(Mandatory=$true)][string]$Path)
$ErrorActionPreference = "Continue"
$files = if (Test-Path $Path -PathType Container) {
    Get-ChildItem $Path -Recurse -File -Include *.md,*.txt | Where-Object { $_.FullName -notmatch 'templates' }
} else { Get-Item $Path }

$empty = '显著提升|大幅优化|有效改善|赋能|闭环|深度融合|全面提升'
$closing = '综上所述|总而言之|归根到底|一言以蔽之'
$issues = New-Object System.Collections.ArrayList
$seenAbbr = @{}

foreach ($f in $files) {
    $lines = [IO.File]::ReadAllLines($f.FullName)
    $prevLevel = 0
    $paraLine = 0
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $ln = $i + 1
        $t = $lines[$i].Trim()

        if ($t -match '^(#{1,6})\s') {
            $lvl = $Matches[1].Length
            if ($prevLevel -gt 0 -and $lvl -gt $prevLevel + 1) {
                [void]$issues.Add("$($f.Name):$ln 标题从 H$prevLevel 跳到 H$lvl")
            }
            $prevLevel = $lvl
        }

        if ($t -match $empty) { [void]$issues.Add("$($f.Name):$ln 空洞词 -> $t") }
        if ($t -match $closing) { [void]$issues.Add("$($f.Name):$ln 套话收尾 -> $t") }

        foreach ($m in [regex]::Matches($t, '[A-Z]{2,6}')) {
            $w = $m.Value
            if (-not $seenAbbr.ContainsKey($w)) {
                $seenAbbr[$w] = $true
                $ctx = $lines[([Math]::Max(0,$i-1))..([Math]::Min($lines.Count-1,$i+1))] -join ' '
                if ($ctx -notmatch "[（(]$w[）)]" -and $ctx -notmatch "$w\s*[（(]") {
                    [void]$issues.Add("$($f.Name):$ln 缩写 $w 首次出现无全称")
                }
            }
        }

        if ($t -and $t -notmatch '^(#{1,6}\s|\||```|>|[-*+]\s|\d+\.\s)') {
            foreach ($s in ($t -split '[。；!?]')) {
                if ($s.Length -gt 60) { [void]$issues.Add("$($f.Name):$ln 长句 $($s.Length) 字 -> $($s.Substring(0,20))...") }
            }
        }
    }
}

Write-Output "检查 $($files.Count) 个文件。"
if ($issues.Count -eq 0) { Write-Output "未命中问题。"; exit 0 }
Write-Output "命中 $($issues.Count) 处："
$issues | Select-Object -First 60 | ForEach-Object { Write-Output "  $_" }
exit 1
