#requires -Version 7.7
$ErrorActionPreference='Stop'
$stock='/mnt/data/stock-oracle-20261215'
. "$stock/host/tools/Invoke-KokoroPrecomputedDecoder.ps1" -Mode Library -CompiledAssembly "$stock/prior/lib/Kokoro.OfflineRender.dll" -Threads 4 -Seed 17
function Read-Pcm([string]$Path){$bytes=[IO.File]::ReadAllBytes($Path);if([BitConverter]::ToUInt16($bytes,20) -ne 3 -or [BitConverter]::ToUInt16($bytes,22) -ne 1 -or [BitConverter]::ToInt32($bytes,24) -ne 24000 -or ($bytes.Length-44)%4 -ne 0){throw 'Wav format'};$a=[float[]]::new(($bytes.Length-44)/4);[Buffer]::BlockCopy($bytes,44,$a,0,$bytes.Length-44);return ,$a}
function DeltaNorm([float[]]$A,[float[]]$B,[int]$First,[int]$End){if($A.Length -ne $B.Length -or $First -lt 0 -or $End -gt $A.Length){throw 'extent'};$sum=[double]0;for($i=$First;$i -lt $End;$i++){$v=[double]$A[$i]-$B[$i];$sum+=$v*$v};[Math]::Sqrt($sum)}
$rows=foreach($id in 7..9){$r=Import-Csv "$PSScriptRoot/reference/$id-capture.csv";$m=[int]$r.Ticks;$first=[int]$r.First;$count=[int]$r.Count;$lo=($first-4)*300;$hi=($first+$count+4)*300;$src=Read-OfflineArray "$PSScriptRoot/output/$id-source-original.bin" ([float]) ($m*300)
 foreach($arm in @(@('HarmonicOff','factors','quiet'),@('NoiseRaised','factors','loud'),@('Suppressed','output','gated'))){$s=Read-OfflineArray "$PSScriptRoot/$($arm[1])/$id-source-$($arm[2]).bin" ([float]) ($m*300);$norm=DeltaNorm $src $s 0 $src.Length;if($norm -eq 0){throw 'No perturbation'}
 foreach($field in @('Oral','Voiced','Acquired')){$base=Read-Pcm "$PSScriptRoot/output/$id-$field-Original.wav";$altered=Read-Pcm "$PSScriptRoot/$($arm[1])/$id-$field-$($arm[0]).wav";$local=DeltaNorm $base $altered $lo $hi;[pscustomobject]@{Id=$id;Factor=$arm[0];Field=$field;SourceDeltaNorm=$norm;LocalOutputDeltaNorm=$local;LocalResponseRatio=$local/$norm;FullResponseRatio=(DeltaNorm $base $altered 0 $base.Length)/$norm}}
 }}
$rows|Export-Csv "$PSScriptRoot/source-response.csv"
$audition=[Collections.Generic.List[float]]::new();$silence=[float[]]::new(12000);foreach($id in 7..9){foreach($condition in @(@('output','Original'),@('factors','HarmonicOff'))){foreach($field in @('Oral','Voiced','Acquired')){$audition.AddRange((Read-Pcm "$PSScriptRoot/$($condition[0])/$id-$field-$($condition[1]).wav"));$audition.AddRange($silence)}};$audition.AddRange($silence)}
Write-OfflineWave "$PSScriptRoot/Source-Audition.wav" $audition.ToArray()
$(foreach($folder in @('output','factors')){Get-ChildItem "$PSScriptRoot/$folder" -Filter '*-effects.csv'|ForEach-Object{Import-Csv $_.FullName}})|Export-Csv "$PSScriptRoot/effects.csv"
foreach($folder in @('stock-source','stock-native')){Get-ChildItem "$PSScriptRoot/$folder" -Filter '*-observation.csv'|ForEach-Object{Import-Csv $_.FullName}|Export-Csv "$PSScriptRoot/$folder.csv"}
