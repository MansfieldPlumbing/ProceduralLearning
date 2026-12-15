#requires -Version 7.7
param([string[]]$Texts=@('Say code again.','Say cone again.'),[string]$Destination="$PSScriptRoot/output")
$ErrorActionPreference='Stop'
. "$PSScriptRoot/host/tools/Invoke-KokoroPrecomputedDecoder.ps1" -Mode Library -CompiledAssembly "$PSScriptRoot/prior/lib/Kokoro.OfflineRender.dll" -Threads 4 -Seed 17
$runtime='/mnt/data/heart-runtime-20261215/portable'
$pronounce=[Reflection.Assembly]::LoadFrom("$runtime/Phonemizer.dll").GetType('CoreDriver',$true).GetMethod('Run').CreateDelegate([Func[string,object]])
$null=[IO.Directory]::CreateDirectory($Destination)
$id=0
foreach($sentence in $Texts){
 $id++;$result=$pronounce.Invoke($sentence);if(!$result.Complete){throw "Incomplete: $sentence"};$phones=[string]$result.KokoroPhones
 $clock=[Diagnostics.Stopwatch]::StartNew();$r=Invoke-OfflineSpeech -Phonemes $phones -Voice af_heart
 $stem=Join-Path $Destination "$id-stock";Write-OfflineWave "$stem.wav" $r.Pcm;Write-OfflineArray "$stem.bin" $r.Features
 Write-OfflineArray "$stem-F0.bin" $r.F0;Write-OfflineArray "$stem-N.bin" $r.N;Write-OfflineArray "$stem-D.bin" $r.Durations;Write-OfflineArray "$stem-style.bin" $r.AcousticStyle
 [pscustomobject]@{Id=$id;Text=$sentence;Phones=$phones;Duration=($r.Durations -join ';');Ticks=$r.F0.Length;FieldValues=$r.Features.Length;Samples=$r.Pcm.Length;Ms=$clock.Elapsed.TotalMilliseconds;WavHash=(Get-FileHash "$stem.wav").Hash;FieldHash=(Get-FileHash "$stem.bin").Hash}|Export-Csv "$Destination/stock.csv" -Append
 "Rendered $sentence /$phones/ $($r.Pcm.Length) samples $($clock.Elapsed.TotalMilliseconds)ms"
}
