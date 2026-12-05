param([Parameter(Mandatory=$true)][string]$Path)
$ErrorActionPreference = "Continue"
$text = Get-Content -LiteralPath $Path -Raw -Encoding UTF8
$lines = [IO.File]::ReadAllLines($Path)

$pats = @(
    @{ n="进行/加以+名词"; p='(进行|加以|予以)(了)?(讨论|处理|分析|研究|优化|改进|说明|确认)' },
    @{ n="被…所…";       p='被[^，。]{1,10}所' },
    @{ n="作为一个";        p='作为一个' },
    @{ n="对于…来说";      p='对于[^，。]{1,10}来说' },
    @{ n="通过…的方式";    p='通过[^，。]{1,15}(的方式|的方法|的途径)' },
    @{ n="在…的情况下";    p='在[^，。]{1,15}的情况下' },
    @{ n="填充副词";        p='(非常|十分|极其|基本上|事实上|可以说|在一定程度上)' },
    @{ n="三点省略号";      p='(?<!\.)\.\.\.(?!\.)' },
    @{ n="连用句号";        p='。。' },
    @{ n="半角标点在中文间"; p='[\u4e00-\u9fa5],[\u4e00-\u9fa5]' }
)

$issues = New-Object System.Collections.ArrayList
for ($i = 0; $i -lt $lines.Count; $i++) {
    $t = $lines[$i]
    if (-not $t.Trim()) { continue }
    foreach ($p in $pats) {
        if ($t -match $p.p) { [void]$issues.Add("$($i+1) [$($p.n)] $($t.Trim())") }
    }
    $deCount = ([regex]::Matches($t, '的')).Count
    if ($deCount -ge 4 -and $t.Length -lt 80) { [void]$issues.Add("$($i+1) [的连用 $deCount 次] $($t.Trim())") }
}

$sents = [regex]::Split($text, '[。！？\r\n]+') | Where-Object { $_.Trim().Length -gt 0 }
$long = ($sents | Where-Object { $_.Length -gt 60 }).Count
$avg = if ($sents.Count) { [Math]::Round((($sents | Measure-Object -Property Length -Average).Average), 1) } else { 0 }

Write-Output "句数 $($sents.Count)，平均 $avg 字，超 60 字 $long 句。"
if ($issues.Count -eq 0) { Write-Output "未命中模式。"; exit 0 }
Write-Output "命中 $($issues.Count) 处："
$issues | Select-Object -First 50 | ForEach-Object { Write-Output "  $_" }
exit 1
