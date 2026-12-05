param([Parameter(Mandatory=$true)][string]$Path)
$ErrorActionPreference = "Continue"
$ext = @("*.cs","*.py","*.ps1","*.rs","*.ts","*.js","*.java","*.cpp","*.c")
$files = if (Test-Path $Path -PathType Container) { Get-ChildItem $Path -Recurse -File -Include $ext } else { @(Get-Item $Path) }

$flavors = @(
    @{ n="命名诈骗";   p='(get|set)[A-Z]\w*\s*\([^)]*\)\s*\{[^}]*(Save|Insert|Delete|Remove)Changes' },
    @{ n="空 catch";   p='catch\s*(\([^)]*\))?\s*\{\s*\}' },
    @{ n="TODO 化石";   p='//\s*(TODO|FIXME|HACK)' },
    @{ n="魔法数字";   p='[<>=!]=?\s*(86400|3600|1000000|255|1024\s*\*\s*1024)\b' },
    @{ n="全局可变";   p='(static|global)\s+\w*(Dictionary|List|Map|\[\])\s*\w*\s*=' },
    @{ n="拼写化石";   p='\b(recieve|recieved|lenght|seprate|occured|definately|paramter)\b' },
    @{ n="注释说谎";   p='//\s*(返回|null|returns?)\s*(null|nothing)' }
)

$counts = @{}
$hits = New-Object System.Collections.ArrayList
foreach ($f in $files) {
    $i = 0
    foreach ($line in [IO.File]::ReadAllLines($f.FullName)) {
        $i++
        foreach ($fl in $flavors) {
            if ($line -match $fl.p) {
                $counts[$fl.n] = 1 + $(if ($counts.ContainsKey($fl.n)) { $counts[$fl.n] } else { 0 })
                [void]$hits.Add("$($f.Name):$i [$($fl.n)] $($line.Trim())")
            }
        }
    }
}

Write-Output "扫描 $($files.Count) 个文件。"
if ($hits.Count -eq 0) { Write-Output "没有命中味道清单——这段代码没什么好吐的。"; exit 1 }
Write-Output "命中 $($hits.Count) 处，按味道统计："
$counts.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { Write-Output ("  {0}: {1}" -f $_.Key, $_.Value) }
Write-Output "取样："
$hits | Select-Object -First 25 | ForEach-Object { Write-Output "  $_" }
exit 0
