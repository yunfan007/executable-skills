param(
    [string]$Repo = ".",
    [string]$Since = "1.year.ago"
)
$ErrorActionPreference = "Continue"
Push-Location $Repo

$log = & git log --since=$Since --pretty=format:'%H|%ad|%s' --date=short --numstat 2>&1
if ($LASTEXITCODE -ne 0) { Write-Output "不是 git 仓库或 git 不可用：$Repo"; Pop-Location; exit 1 }

$commits = @()
$cur = $null
foreach ($line in $log) {
    if ($line -match '^([0-9a-f]{40})\|(\S+)\|(.*)$') {
        if ($cur) { $commits += $cur }
        $cur = [pscustomobject]@{ Hash=$Matches[1].Substring(0,8); Date=$Matches[2]; Subj=$Matches[3]; Added=0; Files=0; NewFiles=@() }
    } elseif ($line -match '^(\d+|-)\t(\d+|-)\t(.+)$' -and $cur) {
        $add = if ($Matches[1] -eq '-') { 0 } else { [int]$Matches[1] }
        $cur.Added += $add
        $cur.Files++
    }
}
if ($cur) { $commits += $cur }

$sizes = $commits | Where-Object { $_.Added -gt 0 } | ForEach-Object { $_.Added } | Sort-Object
if ($sizes.Count -eq 0) { Write-Output "区间内没有代码改动。"; Pop-Location; exit 0 }

$p50 = $sizes[[int]($sizes.Count * 0.5)]
$p90 = $sizes[[Math]::Min($sizes.Count - 1, [int]($sizes.Count * 0.9))]
Write-Output "=== 规模分布 ==="
Write-Output ("提交 {0} 个（含改动 {1}）；单次新增行 中位数 {2}，P90 {3}，最大 {4}" -f $commits.Count, $sizes.Count, $p50, $p90, ($sizes | Select-Object -Last 1))

$big = $commits | Where-Object { $_.Added -gt 500 } | Sort-Object Added -Descending
Write-Output "=== 超大提交（>500 行）$($big.Count) 个 ==="
$big | Select-Object -First 15 | ForEach-Object { Write-Output ("  {0} {1} +{2} {3}" -f $_.Hash, $_.Date, $_.Added, $_.Subj) }

Write-Output "=== 日内连击（同一日期 >= 5 个提交）==="
$byDay = $commits | Group-Object Date | Where-Object { $_.Count -ge 5 }
$byDay | Sort-Object Count -Descending | Select-Object -First 10 | ForEach-Object { Write-Output ("  {0}: {1} 个" -f $_.Name, $_.Count) }
if (-not $byDay) { Write-Output "  无" }

Pop-Location
Write-Output "以上为形态证据原始数据；需结合声明层与文本层给区间，不要据此下点值。"
exit 0
