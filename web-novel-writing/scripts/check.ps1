param([Parameter(Mandatory=$true)][string]$Path)
$ErrorActionPreference = "Continue"
$files = if (Test-Path $Path -PathType Container) { Get-ChildItem $Path -Recurse -File -Include *.md,*.txt } else { @(Get-Item $Path) }
$issues = New-Object System.Collections.ArrayList

foreach ($f in $files) {
    $text = Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8
    $han = ([regex]::Matches($text, '[\u4e00-\u9fa5]')).Count
    $quotes = ([regex]::Matches($text, '[“”"]')).Count / 2
    $ratio = if ($han) { [Math]::Round(($quotes * 20 / $han) * 100, 0) } else { 0 }

    Write-Output ("{0}：{1} 字，对话约 {2}%，估算 {3}%" -f $f.Name, $han, $quotes, $ratio)
    if ($han -lt 1800) { [void]$issues.Add("$($f.Name)：字数 $han 低于 1800") }
    if ($han -gt 3500) { [void]$issues.Add("$($f.Name)：字数 $han 高于 3500，考虑拆章") }

    $lines = [IO.File]::ReadAllLines($f.FullName)
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $t = $lines[$i]
        if ($t -match '与此同时|另一边|他不知道的是|此刻在城市另一头') {
            [void]$issues.Add("$($f.Name):$($i+1) 疑似视角切换 -> $($t.Trim().Substring(0,[Math]::Min(30,$t.Trim().Length)))")
        }
    }

    $tail = ($lines | Where-Object { $_.Trim() } | Select-Object -Last 3) -join ' '
    if ($tail -match '睡着了|闭上眼|天亮了|夜深了') {
        [void]$issues.Add("$($f.Name)：章末为静态收尾 -> $tail")
    }
}

Write-Output "检查 $($files.Count) 个文件。"
if ($issues.Count -eq 0) { Write-Output "未命中问题。"; exit 0 }
$issues | ForEach-Object { Write-Output "  $_" }
exit 1
