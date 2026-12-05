param([Parameter(Mandatory=$true)][string]$Json)
$ErrorActionPreference = "Continue"
try { $doc = Get-Content -LiteralPath $Json -Raw -Encoding UTF8 | ConvertFrom-Json }
catch { Write-Output "JSON 无法解析：$($_.Exception.Message)"; exit 1 }

$issues = New-Object System.Collections.ArrayList
if (-not $doc.meta -or -not $doc.meta.title) { [void]$issues.Add("缺少 meta.title") }
if (-not $doc.articles -or $doc.articles.Count -eq 0) { Write-Output "缺少 articles 数组"; exit 1 }

$catOk = @("定义","义务","禁止","权利","罚则","期限","例外")
$ids = @{}
$prev = 0
foreach ($a in $doc.articles) {
    if (-not $a.id) { [void]$issues.Add("存在无 id 的条文"); continue }
    if ($a.id -notmatch '^第(\d+)条$') { [void]$issues.Add("$($a.id)：条号格式应为 第X条") }
    else {
        $n = [int]$Matches[1]
        if ($ids.ContainsKey($n)) { [void]$issues.Add("条号重复：$($a.id)") }
        if ($n -le $prev) { [void]$issues.Add("条号未递增：$prev -> $n") }
        $prev = [Math]::Max($prev, $n)
        $ids[$n] = $true
    }
    if (-not $a.text -or $a.text.Trim().Length -lt 4) { [void]$issues.Add("$($a.id)：正文为空或过短") }
    if (-not $a.category) { [void]$issues.Add("$($a.id)：缺少 category") }
    else {
        foreach ($c in $a.category) { if ($catOk -notcontains $c) { [void]$issues.Add("$($a.id)：category 值不合法 -> $c") } }
        if ($a.text -match '但|除外' -and $a.category -notcontains "例外") {
            [void]$issues.Add("$($a.id)：正文含但书/除外，category 未标 例外")
        }
    }
}

function CheckSource($item, $label) {
    if (-not $item.source) { [void]$script:issues.Add("${label}：缺少 source 条号"); return }
    foreach ($m in [regex]::Matches([string]$item.source, '第(\d+)条')) {
        $n = [int]$m.Groups[1].Value
        if (-not $script:ids.ContainsKey($n)) {
            [void]$script:issues.Add("${label}：引用第 $n 条，文内不存在")
        }
    }
}

$n = 0
foreach ($o in $doc.obligations) { $n++; if (-not $o.subject -or -not $o.action) { [void]$issues.Add("义务 $n：缺少 subject 或 action") }; CheckSource $o "义务 $n" }
foreach ($r in $doc.rights) { $n++; if (-not $r.subject -or -not $r.right) { [void]$issues.Add("权利 $($r.source)：缺少 subject 或 right") }; CheckSource $r "权利 $($r.source)" }
foreach ($p in $doc.penalties) { CheckSource $p "罚则 $($p.behavior)" }
foreach ($d in $doc.deadlines) { if (-not $d.duration) { [void]$issues.Add("期限 $($d.matter)：缺少 duration") }; CheckSource $d "期限 $($d.matter)" }

Write-Output "条文 $($doc.articles.Count) 条，义务 $($doc.obligations.Count)，权利 $($doc.rights.Count)，罚则 $($doc.penalties.Count)，期限 $($doc.deadlines.Count)。"
if ($issues.Count -eq 0) { Write-Output "结构校验通过。"; exit 0 }
Write-Output "发现 $($issues.Count) 个问题："
$issues | Select-Object -First 40 | ForEach-Object { Write-Output "  $_" }
exit 1
