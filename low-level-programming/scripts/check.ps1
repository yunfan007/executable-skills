param([Parameter(Mandatory=$true)][string]$Path)
$ErrorActionPreference = "Stop"
$ext = @("*.c","*.h","*.cpp","*.hpp","*.cc","*.rs")
$files = Get-ChildItem $Path -Recurse -File -Include $ext -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -notmatch '\\(target|bin|obj|\.git|node_modules)\\' }
$hits = New-Object System.Collections.ArrayList

$rules = @(
    @{ name="危险字符串函数"; pat='\b(strcpy|strcat|gets)\s*\(' ; hint="换 strncpy_s / memcpy 带长度" },
    @{ name="紧凑布局";       pat='#pragma\s+pack\s*\(\s*1' ; hint="运行期结构不要 1 字节打包" },
    @{ name="未对齐指针强转";  pat='\*\s*\(\s*(int|long|float|double|uint32_t|uint64_t|u32|u64)\s*\*\s*\)\s*\(' ; hint="可能产生未对齐访问" },
    @{ name="sizeof 取指针";  pat='mem(cpy|set)\s*\([^;]*,\s*sizeof\s*\(\s*(p|ptr|s|src|dst|buf|data|arg)\s*\)\s*\)' ; hint="第三参取了指针大小" }
)

foreach ($f in $files) {
    $lines = [IO.File]::ReadAllLines($f.FullName)
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $ln = $lines[$i]
        if ($ln -match '^\s*(//|#|\*)') { continue }

        foreach ($r in $rules) {
            if ($ln -match $r.pat) {
                [void]$hits.Add(("{0}:{1}  [{2}] {3}" -f $f.Name, ($i+1), $r.name, $ln.Trim()))
            }
        }

        # malloc/calloc 赋值后三行内是否有判空
        if ($ln -match '(\w+)\s*=\s*(?:\([^)]*\)\s*)?(malloc|calloc|realloc)\s*\(') {
            $var = $Matches[1]
            $window = ($lines[([Math]::Max(0,$i))..([Math]::Min($lines.Count-1,$i+3))] -join "`n")
            if ($window -notmatch "!\s*$var\b|$var\s*==\s*(NULL|nullptr)|$var\s*!=\s*(NULL|nullptr)") {
                [void]$hits.Add(("{0}:{1}  [分配未判空] {2}" -f $f.Name, ($i+1), $ln.Trim()))
            }
        }

        # volatile 作为跨线程同步
        if ($ln -match 'volatile\s+(int|long|bool|BOOL)\s+\w+' -and $ln -match '^\s*(static\s+)?volatile') {
            [void]$hits.Add(("{0}:{1}  [volatile 当同步] {2}" -f $f.Name, ($i+1), $ln.Trim()))
        }
    }
}

if ($hits.Count -eq 0) {
    Write-Output "扫描 $($files.Count) 个文件，未命中已知风险模式。"
    exit 0
}
Write-Output "扫描 $($files.Count) 个文件，命中 $($hits.Count) 处："
$hits | Select-Object -First 40 | ForEach-Object { Write-Output "  $_" }
exit 1
