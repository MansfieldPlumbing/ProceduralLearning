param([string]$Root,[string]$Source)
$ErrorActionPreference='Stop'
[void][Reflection.Assembly]::LoadFrom((Join-Path $Root 'lib/Dev.MansfieldPlumbing.English.Driver.5DF96F16D24C38A0.dll'))
$t=[IO.File]::ReadAllText($Source);$p=$t.Substring($t.IndexOf('  Alice was beginning',[StringComparison]::Ordinal)).Split("`n`n",[StringSplitOptions]::RemoveEmptyEntries)[8]
[CoreEngine].GetMethods()|Where-Object {$_.Name -in 'Scan','ScanNext','Result'}|ForEach-Object {"METHOD $_"}
"BEGIN length=$($p.Length)"
$e=[CoreEngine]::new();$e.Polish=$false;$sw=[Diagnostics.Stopwatch]::StartNew();$e.Scan($p);"SCAN ms=$($sw.Elapsed.TotalMilliseconds) occurrences=$($e.Occurrences.Count)";$sw.Restart();$r=$e.Result($p);"RESULT ms=$($sw.Elapsed.TotalMilliseconds) complete=$($r.Complete)"
