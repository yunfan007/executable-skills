param([Parameter(Mandatory=$true)][string]$Path)
$ErrorActionPreference = "Continue"
$fail = 0
Push-Location $Path

function Step($name, $cmd) {
    Write-Output "=== $name ==="
    $out = & cmd /c $cmd 2>&1
    $code = $LASTEXITCODE
    $tail = ($out | Select-Object -Last 15) -join "`n"
    Write-Output ($out | Select-Object -Last 40 | Out-String).Trim()
    if ($code -ne 0) {
        Write-Output "结果：失败（退出码 $code）"
        $script:fail = 1
    } else {
        Write-Output "结果：通过"
    }
}

Step "fmt" "cargo fmt --all -- --check"
Step "clippy" "cargo clippy --all-targets --all-features -- -D warnings"
Step "test" "cargo test --all-features"

if (Test-Path "deny.toml") { Step "deny" "cargo deny check" }
else { Write-Output "=== 依赖审计 ===`n未发现 deny.toml，跳过；需要时运行 cargo audit" }

Pop-Location
exit $fail
