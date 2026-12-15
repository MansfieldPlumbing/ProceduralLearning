#requires -Version 7.7
param([string]$Destination="$PSScriptRoot/output",[int[]]$Ids=@(7,8,9))
$ErrorActionPreference='Stop'
$stock='/mnt/data/stock-oracle-20261215'
. "$stock/host/tools/Invoke-KokoroPrecomputedDecoder.ps1" -Mode Library -CompiledAssembly "$stock/prior/lib/Kokoro.OfflineRender.dll" -Threads 4 -Seed 17
Add-Type -Path "$PSScriptRoot/Temporal.cs"
Add-Type -Path "$PSScriptRoot/Anatomy-Paired.cs"
if((Get-FileHash "$Destination/manifest.csv").Hash -cne (Get-Content "$Destination/manifest.sha256" -Raw).Trim()){throw 'Manifest changed'}
$cases=Import-Csv "$Destination/manifest.csv";$directions=foreach($case in $cases|Where-Object Split -eq 'Fit'){[pscustomobject]@{Place=[int]$case.Place;Values=Read-OfflineArray "$Destination/$($case.Id)-direction.bin" ([float]) 5120}}
foreach($case in $cases|Where-Object{$_.Split -eq 'Test' -and [int]$_.Id -in $Ids}){
 $id=$case.Id;$row=Import-Csv "$Destination/$id-capture.csv";$m=[int]$row.Ticks;$first=[int]$row.First;$count=[int]$row.Count;$end=$first+$count
 if(Test-Path "$Destination/$id-evaluation.csv"){throw "Already evaluated $id"}
 $durs=Read-OfflineArray "$Destination/$id-D.bin" ([int]) ($case.NasalPhones.Length+2);$f0=Read-OfflineArray "$Destination/$id-F0.bin" ([float]) $m;$st=Read-OfflineArray "$Destination/$id-Style.bin" ([float]) 128;$or=Read-OfflineArray "$Destination/$id-Oral.bin" ([float]) (512*$m);$nr=Read-OfflineArray "$Destination/$id-Nasal.bin" ([float]) (512*$m)
 $shared=[TemporalNasal]::Mean([float[][]]@($directions|Where-Object Place -ne ([int]$case.Place)|ForEach-Object{,$_.Values}));$place=[TemporalNasal]::Mean([float[][]]@($directions|Where-Object Place -eq ([int]$case.Place)|ForEach-Object{,$_.Values}));Write-OfflineArray "$Destination/$id-shared.bin" $shared;Write-OfflineArray "$Destination/$id-place.bin" $place
 $rec=[Collections.Generic.List[OfflineLevelRecord]]::new();$draw=New-OfflineDraws ($m*300);$base=Invoke-OfflineGenerator $or $st $f0 $draw.Uniform $draw.Harmonic $draw.Extra -TokenDurations $durs -LevelMode Live -LevelRecords $rec
 $states=[Collections.Generic.Dictionary[string,object]]::new([StringComparer]::Ordinal);foreach($r in $rec){$states.Add($r.Name,$r)};if($states.Count -ne 48){throw 'Missing states'}
 $target=Invoke-OfflineGenerator $nr $st $f0 $draw.Uniform $draw.Harmonic $draw.Extra -TokenDurations $durs -LevelMode Supplied -SuppliedLevels $states
 $arms=[ordered]@{Baseline=$or;FullNasal=$nr;OracleClosure=[AnatomyProbe]::Local($or,$nr,$first,$count);OracleExtended=[AnatomyProbe]::Local($or,$nr,$first-4,$count+8);SharedClosure=[TemporalNasal]::Move($or,$shared,$first,$count,2);SharedAnticipation=[TemporalNasal]::Move($or,$shared,$first,$count,1);SharedRelease=[TemporalNasal]::Move($or,$shared,$first,$count,4);SharedCombined=[TemporalNasal]::Move($or,$shared,$first,$count,7);SwappedLobes=[TemporalNasal]::Move($or,$shared,$first,$count,7,$true);PlaceCombined=[TemporalNasal]::Move($or,$place,$first,$count,7)}
 foreach($name in $arms.Keys){$pcm=switch($name){'Baseline'{,$base};'FullNasal'{,$target};default{,(Invoke-OfflineGenerator $arms[$name] $st $f0 $draw.Uniform $draw.Harmonic $draw.Extra -TokenDurations $durs -LevelMode Supplied -SuppliedLevels $states)}};Write-OfflineWave "$Destination/$id-$name.wav" $pcm
  foreach($window in @('Anticipation','Closure','Release','Extended')){$lo=switch($window){'Anticipation'{$first-4};'Closure'{$first};'Release'{$end};'Extended'{$first-4}};$hi=switch($window){'Anticipation'{$first};'Closure'{$end};'Release'{$end+4};'Extended'{$end+4}};[pscustomobject]@{Id=$id;Place=$case.Place;Arm=$name;Window=$window;BandErrorDb=[AnatomyProbe]::Distance([AnatomyProbe]::Bands($pcm,$lo*300,$hi*300),[AnatomyProbe]::Bands($target,$lo*300,$hi*300));SNR=[AnatomyProbe]::SNR($target,$pcm,$lo*300,$hi*300);FieldRMSE=[Math]::Sqrt([TemporalNasal]::Energy($arms[$name],$nr,$lo,$hi)/(512*($hi-$lo)))}|Export-Csv "$Destination/$id-evaluation.csv" -Append}
 }
 "Rendered $id $($case.Oral) -> $($case.Nasal)"
}
