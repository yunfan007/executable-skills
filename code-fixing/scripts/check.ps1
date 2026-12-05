param(
    [string]$Repo = ".",
    [Parameter(Mandatory=$true)][string]$Command,
    [int]$Times = 20
)
$ErrorActionPreference = "Continue"
$log = Join-Path $Repo "repro.md"
$env_dump = "OS=$([Environment]::OSVersion.VersionString) | PS=$($PSVersionTable.PSVersion) | TZ=$([TimeZoneInfo]::Local.Id) | Culture=$([Globalization.CultureInfo]::CurrentCulture.Name)"
$pass = 0; $fail = 0; $firstFail = ""

for ($i = 1; $i -le $Times; $i++) {
    $out = & cmd /c $Command 2>&1
    if ($LASTEXITCODE -eq 0) {
        $pass++
    } else {
        $fail++
        if (-not $firstFail) { $firstFail = ($out | Select-Object -Last 25 | Out-String).Trim() }
    }
}

$verdict = if ($fail -eq $Times) { "稳定失败（确定性复现）" }
           elseif ($fail -eq 0) { "全部通过（当前不复现）" }
           else { "偶发失败（非确定性）" }

$body = @(
    "# 复现记录",
    "",
    "- 命令：``$Command``",
    "- 次数：$Times，通过 $pass，失败 $fail",
    "- 判定：$verdict",
    "- 环境：$env_dump",
    "",
    "## 首条失败输出",
    "",
    "    " + ($firstFail -replace "`r?`n", "`r`n    ")
) -join "`r`n"
Set-Content -LiteralPath $log -Value $body -Encoding utf8

Write-Output "命令：$Command"
Write-Output "通过 $pass / 失败 $fail ，判定：$verdict"
Write-Output "记录写入：$log"
if ($verdict -like "偶发*") { Write-Output "提示：先降并发或固定种子/时钟，把偶发变成必现。" }

if ($fail -eq $Times) { exit 0 }
elseif ($fail -eq 0) { exit 1 }
else { exit 2 }
