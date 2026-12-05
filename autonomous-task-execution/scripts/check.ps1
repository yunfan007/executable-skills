param([Parameter(Mandatory=$true)][string]$Plan)
$ErrorActionPreference = "Continue"
try { $p = Get-Content -LiteralPath $Plan -Raw -Encoding UTF8 | ConvertFrom-Json }
catch { Write-Output "JSON 无法解析：$($_.Exception.Message)"; exit 1 }

$issues = New-Object System.Collections.ArrayList
if (-not $p.goal) { [void]$issues.Add("缺少 goal") }
if (-not $p.steps -or $p.steps.Count -eq 0) { Write-Output "缺少 steps"; exit 1 }

$states = @("todo","doing","done","blocked")
$ids = @{}
$done = 0
foreach ($s in $p.steps) {
    if (-not $s.id) { [void]$issues.Add("存在无 id 的步骤") }
    elseif ($ids.ContainsKey($s.id)) { [void]$issues.Add("步骤 id 重复：$($s.id)") }
    else { $ids[$s.id] = $true }

    if (-not $s.done_when) { [void]$issues.Add("$($s.id)：缺少 done_when（完成判据）") }
    if (-not $s.rollback) { [void]$issues.Add("$($s.id)：缺少 rollback（回滚点）") }
    if ($states -notcontains $s.status) { [void]$issues.Add("$($s.id)：非法状态 $($s.status)") }
    if ($s.status -eq "done") {
        $done++
        if (-not $s.evidence) { [void]$issues.Add("$($s.id)：标为 done 但没有 evidence") }
        elseif ($s.evidence -match '^\s*(已|ok|done|完成)\s*$') { [void]$issues.Add("$($s.id)：evidence 不能是结论词，要命令输出或文件路径") }
    }
}

$total = $p.steps.Count
Write-Output "目标：$($p.goal)"
Write-Output "步骤 $total 个，done $done 个，进度 $([Math]::Round($done * 100 / $total))%。"
if ($issues.Count -eq 0) { Write-Output "状态机合法。"; exit 0 }
Write-Output "发现 $($issues.Count) 个问题："
$issues | ForEach-Object { Write-Output "  $_" }
exit 1
