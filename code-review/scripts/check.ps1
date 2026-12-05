param(
    [string]$Repo = ".",
    [string]$Base = "main"
)
$ErrorActionPreference = "Continue"
Push-Location $Repo

$range = "$Base...HEAD"
$stat = & git diff --stat $range 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Output "无法对比 $range，改用工作区改动。"
    $stat = & git diff --stat 2>&1
    $diff = & git diff 2>&1
    $names = & git diff --name-only 2>&1
} else {
    $diff = & git diff $range 2>&1
    $names = & git diff --name-only $range 2>&1
}

$added = ($diff | Where-Object { $_ -match '^\+' -and $_ -notmatch '^\+\+\+' }).Count
$removed = ($diff | Where-Object { $_ -match '^-' -and $_ -notmatch '^---' }).Count
$src = ($names | Where-Object { $_ -match '\.(rs|ts|tsx|js|py|go|java|cs|cpp|c|h)$' }).Count
$tst = ($names | Where-Object { $_ -match '(test|spec)' }).Count

Write-Output "=== 规模 ==="
Write-Output ("新增 {0} 行 / 删除 {1} 行；源文件 {2} 个，测试文件 {3} 个" -f $added, $removed, $src, $tst)
if ($added + $removed -gt 800) { Write-Output "提示：改动过大，建议拆分后再评。" }
if ($src -gt 3 -and $tst -eq 0) { Write-Output "提示：改了源文件但没动测试。" }

$red = New-Object System.Collections.ArrayList
$rules = @(
    @{ n="空 catch";                p='catch\s*(\([^)]*\))?\s*\{\s*\}' },
    @{ n="except 后无动作";          p='except[^:]*:\s*(pass)?\s*$' },
    @{ n="unwrap/expect";           p='\.(unwrap|expect)\s*\(' },
    @{ n="跳过测试";                 p='(@Ignore|#\[ignore\]|\.skip\(|it\.skip|xfail)' },
    @{ n="sleep 当同步";             p='(sleep|Sleep|Start-Sleep)\s*\(' },
    @{ n="TODO/FIXME 新增";          p='^\+.*\b(TODO|FIXME|XXX)\b' }
)
foreach ($line in $diff) {
    if ($line -notmatch '^\+' -or $line -match '^\+\+\+') { continue }
    foreach ($r in $rules) {
        if ($line -match $r.p) { [void]$red.Add(("[{0}] {1}" -f $r.n, $line.Trim())) }
    }
}

Write-Output "=== 红旗 ==="
if ($red.Count -eq 0) {
    Write-Output "未命中机械红旗。仍需人工检查错误路径、资源释放与并发。"
    Pop-Location; exit 0
}
Write-Output "命中 $($red.Count) 处："
$red | Select-Object -First 40 | ForEach-Object { Write-Output "  $_" }
Pop-Location
exit 1
