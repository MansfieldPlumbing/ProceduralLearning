param([string]$Root)
$ErrorActionPreference='Stop'
[void][Reflection.Assembly]::LoadFrom((Join-Path $Root 'lib/Dev.MansfieldPlumbing.English.Driver.5DF96F16D24C38A0.dll'))
"BEFORE trained=$([CorePhonics]::Trained)";$sw=[Diagnostics.Stopwatch]::StartNew();[CorePhonics]::Train();"AFTER trained=$([CorePhonics]::Trained) ms=$($sw.Elapsed.TotalMilliseconds)"
