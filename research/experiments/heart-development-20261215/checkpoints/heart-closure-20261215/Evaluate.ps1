#requires -Version 7.7
param([string]$Destination="$PSScriptRoot/output",[int[]]$Ids=@(7,8,9))
$ErrorActionPreference='Stop'
$stock='/mnt/data/stock-oracle-20261215'
. "$stock/host/tools/Invoke-KokoroPrecomputedDecoder.ps1" -Mode Library -CompiledAssembly "$stock/prior/lib/Kokoro.OfflineRender.dll" -Threads 4 -Seed 17
Add-Type -Path "$PSScriptRoot/Temporal.cs"
Add-Type -Path "$PSScriptRoot/Anatomy-Paired.cs"
if((Get-FileHash "$Destination/manifest.csv").Hash -cne (Get-Content "$Destination/manifest.sha256" -Raw).Trim()){throw 'Manifest changed'}
$cases=Import-Csv "$Destination/manifest.csv";$directions=foreach($case in $cases|Where-Object Split -eq 'Fit'){[pscustomobject]@{Place=[int]$case.Place;Voice=Read-OfflineArray "$Destination/$($case.Id)-voice.bin" ([float]) 5120;Nasal=Read-OfflineArray "$Destination/$($case.Id)-nasal.bin" ([float]) 5120}}
foreach($case in $cases|Where-Object{$_.Split -eq 'Test' -and [int]$_.Id -in $Ids}){
 $id=$case.Id;$row=Import-Csv "$Destination/$id-capture.csv";$m=[int]$row.Ticks;$first=[int]$row.First;$count=[int]$row.Count;$end=$first+$count
 if(Test-Path "$Destination/$id-evaluation.csv"){throw "Already evaluated $id"}
 $durs=Read-OfflineArray "$Destination/$id-D.bin" ([int]) ($case.VPhones.Length+2);$f0=Read-OfflineArray "$Destination/$id-F0.bin" ([float]) $m;$st=Read-OfflineArray "$Destination/$id-Style.bin" ([float]) 128
 $u=Read-OfflineArray "$Destination/$id-Unvoiced.bin" ([float]) (512*$m);$v=Read-OfflineArray "$Destination/$id-Voiced.bin" ([float]) (512*$m);$n=Read-OfflineArray "$Destination/$id-Nasal.bin" ([float]) (512*$m)
 $others=@($directions|Where-Object Place -ne ([int]$case.Place));$sv=[TemporalNasal]::Mean([float[][]]@($others|ForEach-Object{,$_.Voice}));$sn=[TemporalNasal]::Mean([float[][]]@($others|ForEach-Object{,$_.Nasal}));Write-OfflineArray "$Destination/$id-shared-voice.bin" $sv;Write-OfflineArray "$Destination/$id-shared-nasal.bin" $sn
 $rec=[Collections.Generic.List[OfflineLevelRecord]]::new();$draw=New-OfflineDraws ($m*300);$base=Invoke-OfflineGenerator $v $st $f0 $draw.Uniform $draw.Harmonic $draw.Extra -TokenDurations $durs -LevelMode Live -LevelRecords $rec
 $states=[Collections.Generic.Dictionary[string,object]]::new([StringComparer]::Ordinal);foreach($r in $rec){$states.Add($r.Name,$r)};if($states.Count -ne 48){throw 'Missing states'}
 $upcm=Invoke-OfflineGenerator $u $st $f0 $draw.Uniform $draw.Harmonic $draw.Extra -TokenDurations $durs -LevelMode Supplied -SuppliedLevels $states
 $npcm=Invoke-OfflineGenerator $n $st $f0 $draw.Uniform $draw.Harmonic $draw.Extra -TokenDurations $durs -LevelMode Supplied -SuppliedLevels $states
 $uv=[TemporalNasal]::Move($u,$sv,$first,$count,7);$un=[TemporalNasal]::Move($u,$sn,$first,$count,7);$vn=[TemporalNasal]::Move($v,$sn,$first,$count,7)
 $arms=[ordered]@{Unvoiced=$u;Voiced=$v;Nasal=$n;UVoice=$uv;UNasal=$un;UCombined=[TemporalNasal]::Move($uv,$sn,$first,$count,7);VNasal=$vn;UVoiceAnticipation=[TemporalNasal]::Move($u,$sv,$first,$count,1);VNasalAnticipation=[TemporalNasal]::Move($v,$sn,$first,$count,1);UCombinedAnticipation=[TemporalNasal]::Move([TemporalNasal]::Move($u,$sv,$first,$count,1),$sn,$first,$count,1)}
 $lo=($first-4)*300;$hi=($end+4)*300;$ub=[AnatomyProbe]::Bands($upcm,$lo,$hi);$vb=[AnatomyProbe]::Bands($base,$lo,$hi);$nb=[AnatomyProbe]::Bands($npcm,$lo,$hi)
 foreach($name in $arms.Keys){$pcm=switch($name){'Unvoiced'{,$upcm};'Voiced'{,$base};'Nasal'{,$npcm};default{,(Invoke-OfflineGenerator $arms[$name] $st $f0 $draw.Uniform $draw.Harmonic $draw.Extra -TokenDurations $durs -LevelMode Supplied -SuppliedLevels $states)}};Write-OfflineWave "$Destination/$id-$name.wav" $pcm
 $b=[AnatomyProbe]::Bands($pcm,$lo,$hi);[pscustomobject]@{Id=$id;Place=$case.Place;Arm=$name;UnvoicedError=[AnatomyProbe]::Distance($b,$ub);VoicedError=[AnatomyProbe]::Distance($b,$vb);NasalError=[AnatomyProbe]::Distance($b,$nb);VoicedSNR=[AnatomyProbe]::SNR($base,$pcm,$lo,$hi);NasalSNR=[AnatomyProbe]::SNR($npcm,$pcm,$lo,$hi);FieldVoicedRMSE=[Math]::Sqrt([TemporalNasal]::Energy($arms[$name],$v,$first-4,$end+4)/(512*($count+8)));FieldNasalRMSE=[Math]::Sqrt([TemporalNasal]::Energy($arms[$name],$n,$first-4,$end+4)/(512*($count+8)));DirectionCos=[AnatomyProbe]::Cos($sv,$sn)}|Export-Csv "$Destination/$id-evaluation.csv" -Append
 }
 "Rendered $id $($case.Unvoiced) / $($case.Voiced) / $($case.Nasal)"
}
