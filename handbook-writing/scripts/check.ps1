param([Parameter(Mandatory=$true)][string]$Path)
$ErrorActionPreference = "Continue"
$files = if (Test-Path $Path -PathType Container) { Get-ChildItem $Path -Recurse -File -Include *.md | Sort-Object Name } else { @(Get-Item $Path) }
$issues = New-Object System.Collections.ArrayList

$chapters = @()
foreach ($f in $files) {
    $text = Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8
    if ($text -match '\[\[待定') { [void]$issues.Add("$($f.Name)：存在未清零的 [[待定 占位") }
    if ($text -match '见上文|如下所述|如前所述') { [void]$issues.Add("$($f.Name)：使用了相对引用（见上文/如下所述）") }

    $lines = [IO.File]::ReadAllLines($f.FullName)
    $nums = @()
    foreach ($l in $lines) {
        if ($l -match '^##\s*第\s*(\d+)\s*章') { $nums += [int]$Matches[1] }
        elseif ($l -match '^#\s*第\s*(\d+)\s*章') { $nums += [int]$Matches[1] }
    }
    foreach ($n in $nums) {
        $chapters += [pscustomobject]@{ File=$f.Name; Num=$n; Words=([regex]::Matches($text,'[\u4e00-\u9fa5]')).Count }
    }
}

if ($chapters.Count -gt 1) {
    $sorted = $chapters | Sort-Object Num
    for ($i = 1; $i -lt $sorted.Count; $i++) {
        if ($sorted[$i].Num -ne $sorted[$i-1].Num + 1) {
            [void]$issues.Add("章号跳号：$($sorted[$i-1].Num) -> $($sorted[$i].Num)（$($sorted[$i].File)）")
        }
    }
    $avg = ($sorted | Measure-Object Words -Average).Average
    foreach ($c in $sorted) {
        $dev = [Math]::Abs($c.Words - $avg) / $avg
        if ($dev -gt 0.4) { [void]$issues.Add("第 $($c.Num) 章字数 $($c.Words) 偏离均值 $([Math]::Round($avg)) 超过 40%") }
    }
    Write-Output "共 $($chapters.Count) 章，平均 $([Math]::Round($avg)) 字。"
}

Write-Output "检查 $($files.Count) 个文件。"
if ($issues.Count -eq 0) { Write-Output "未命中问题。"; exit 0 }
$issues | ForEach-Object { Write-Output "  $_" }
exit 1
