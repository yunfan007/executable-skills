param([Parameter(Mandatory=$true)][string]$Csv)
$ErrorActionPreference = "Continue"
$rows = Import-Csv -LiteralPath $Csv -Encoding UTF8
if (-not $rows) { Write-Output "用例表为空或无法解析：$Csv"; exit 1 }

$need = @("ID","功能点","前置","步骤","预期","优先级","类型")
$have = $rows[0].PSObject.Properties.Name
$problems = New-Object System.Collections.ArrayList
foreach ($c in $need) {
    if ($have -notcontains $c) { [void]$problems.Add("缺少列：$c") }
}
if ($problems.Count -gt 0) {
    $problems | ForEach-Object { Write-Output $_ }
    Write-Output "实际列：$($have -join ',')"
    exit 1
}

$vague = '正常|正确|无误|符合预期|显示正常|不报错'
$ids = @{}
$i = 1
foreach ($r in $rows) {
    $i++
    if (-not $r.ID) { [void]$problems.Add("第 $i 行：ID 为空") }
    elseif ($ids.ContainsKey($r.ID)) { [void]$problems.Add("第 $i 行：ID 重复 $($r.ID)") }
    else { $ids[$r.ID] = $true }
    if ($r.ID -and $r.ID -notmatch '^[A-Za-z0-9\u4e00-\u9fa5]+-\d+$') {
        [void]$problems.Add("第 $i 行：ID 格式应为 模块-序号，实际 $($r.ID)")
    }
    if ($r.'优先级' -notmatch '^P[0-3]$') { [void]$problems.Add("第 $i 行：优先级应为 P0-P3，实际 $($r.'优先级')") }
    if (-not $r.'预期') { [void]$problems.Add("第 $i 行：预期为空") }
    elseif ($r.'预期' -match $vague) { [void]$problems.Add("第 $i 行：预期不可判定 -> $($r.'预期')") }
    if (-not $r.'步骤') { [void]$problems.Add("第 $i 行：步骤为空") }
}

$groups = $rows | Group-Object '功能点'
foreach ($g in $groups) {
    $abn = ($g.Group | Where-Object { $_.'类型' -match '异常|边界' }).Count
    if ($abn -eq 0) { [void]$problems.Add("功能点「$($g.Name)」没有异常或边界类用例") }
}

Write-Output "用例 $($rows.Count) 条，功能点 $($groups.Count) 个。"
if ($problems.Count -eq 0) { Write-Output "校验通过。"; exit 0 }
Write-Output "发现 $($problems.Count) 个问题："
$problems | ForEach-Object { Write-Output "  $_" }
exit 1
