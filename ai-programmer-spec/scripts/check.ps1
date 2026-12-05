param([string]$Repo = ".")
$ErrorActionPreference = "Continue"
Push-Location $Repo
$issues = New-Object System.Collections.ArrayList

# 1 构建与测试入口
$buildFiles = @("Cargo.toml","package.json","*.sln","*.csproj","pyproject.toml","go.mod","CMakeLists.txt","Makefile","build.ps1")
$hasBuild = $false
foreach ($b in $buildFiles) { if (Get-ChildItem -Path . -Filter $b -File -ErrorAction SilentlyContinue) { $hasBuild = $true } }
if (-not $hasBuild) { [void]$issues.Add("未找到构建入口（Cargo.toml / package.json / csproj / Makefile 等）") }

$testDirs = @("tests","test","spec","__tests__")
$hasTests = $false
foreach ($d in $testDirs) { if (Test-Path $d) { $hasTests = $true } }
if (-not $hasTests) { [void]$issues.Add("无测试目录（tests/test/spec）") }

# 2 文档是否落后于代码
$srcExt = @("*.rs","*.ts","*.py","*.cs","*.go","*.java","*.cpp","*.c")
$src = Get-ChildItem -Recurse -File -Include $srcExt -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notmatch '\\(node_modules|target|bin|obj|\.git)\\' }
$doc = Get-ChildItem -Recurse -File -Include *.md -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'README|CHANGELOG|设计|方案|架构' }
if ($src.Count -gt 0 -and $doc.Count -gt 0) {
    $newestSrc = ($src | Measure-Object LastWriteTime -Maximum).Maximum
    $newestDoc = ($doc | Measure-Object LastWriteTime -Maximum).Maximum
    if ($newestDoc -lt $newestSrc) {
        [void]$issues.Add("文档落后于代码：代码最新 $($newestSrc.ToString('yyyy-MM-dd HH:mm'))，文档 $($newestDoc.ToString('yyyy-MM-dd HH:mm'))")
    }
}

# 3 源码扫描
$secret = '(?i)(api[_-]?key|secret|password|token)\s*[:=]\s*["''][A-Za-z0-9_\-]{16,}["'']'
$emptyCatch = 'catch\s*(\([^)]*\))?\s*\{\s*\}'
foreach ($f in $src) {
    $lines = [IO.File]::ReadAllLines($f.FullName)
    $funcLen = 0
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match $secret) { [void]$issues.Add("$($f.Name):$($i+1) 疑似硬编码密钥") }
        if ($lines[$i] -match $emptyCatch) { [void]$issues.Add("$($f.Name):$($i+1) 空 catch") }
    }
}
if ($src.Count -gt 0) {
    $longFn = 0
    foreach ($f in $src) {
        $lines = [IO.File]::ReadAllLines($f.FullName)
        $depth = 0; $len = 0
        foreach ($l in $lines) {
            $len++
            $depth += ([regex]::Matches($l, '\{')).Count - ([regex]::Matches($l, '\}')).Count
            if ($depth -le 0) { if ($len -gt 90) { $longFn++ }; $len = 0 }
        }
    }
    if ($longFn -gt 0) { Write-Output "提示：疑似超 90 行的大括号块 $longFn 处（函数长度需人工确认，标准 ≤60 行）" }
}

Write-Output "扫描源文件 $($src.Count) 个，文档 $($doc.Count) 个。"
if ($issues.Count -eq 0) { Write-Output "阻断项为 0。需求澄清与选型理由仍需人工核。"; Pop-Location; exit 0 }
Write-Output "发现 $($issues.Count) 个问题："
$issues | ForEach-Object { Write-Output "  $_" }
Pop-Location
exit 1
