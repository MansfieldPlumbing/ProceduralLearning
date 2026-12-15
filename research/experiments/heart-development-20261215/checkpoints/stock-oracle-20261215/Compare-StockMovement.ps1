#requires -Version 7.7
param([string]$Destination="$PSScriptRoot/matched",[int[]]$Cases=@(1,2,3))
$ErrorActionPreference='Stop'
. "$PSScriptRoot/host/tools/Invoke-KokoroPrecomputedDecoder.ps1" -Mode Library -CompiledAssembly "$PSScriptRoot/prior/lib/Kokoro.OfflineRender.dll" -Threads 4 -Seed 17
$priorPath='/mnt/data/heart-anatomy-20261215';$runtime='/mnt/data/heart-runtime-20261215/portable'
Add-Type -Path "$priorPath/Anatomy-Paired.cs"
$pronounce=[Reflection.Assembly]::LoadFrom("$runtime/Phonemizer.dll").GetType('CoreDriver',$true).GetMethod('Run').CreateDelegate([Func[string,object]])
$null=[IO.Directory]::CreateDirectory($Destination)
$panel=@(@('Say robe again.','Say roam again.',0),@('Say code again.','Say cone again.',1),@('Say lug again.','Say lung again.',2))
foreach($id in $Cases){
 $pair=$panel[$id-1];$place=[int]$pair[2];$oral=$pronounce.Invoke($pair[0]);$nasal=$pronounce.Invoke($pair[1]);if(!$oral.Complete -or !$nasal.Complete){throw 'Incomplete'}
 $op=[string]$oral.KokoroPhones;$np=[string]$nasal.KokoroPhones
 $diff=@(0..($op.Length-1)|Where-Object{$op[$_] -cne $np[$_]});if($op.Length -ne $np.Length -or $diff.Count -ne 1){throw 'Not a minimal pair'}
 $nr=Invoke-OfflineSpeech -Phonemes $np -Voice af_heart -SkipGenerator
 $or=Invoke-OfflineSpeech -Phonemes $op -Voice af_heart -SuppliedDurations $nr.Durations -SuppliedF0 $nr.F0 -SuppliedN $nr.N -SkipGenerator
 $m=$nr.F0.Length;$token=$diff[0]+1;$first=0;for($i=0;$i -lt $token;$i++){$first+=2*$nr.Durations[$i]};$count=2*$nr.Durations[$token];$end=$first+$count
 if($nr.Features.Length -ne 512*$m -or $or.Features.Length -ne 512*$m -or $or.Durations.Count -ne $nr.Durations.Count){throw 'Field shape'}
 $rec=[Collections.Generic.List[OfflineLevelRecord]]::new();$draw=New-OfflineDraws ($m*300);$matchedStyle=$nr.AcousticStyle
 $basePcm=Invoke-OfflineGenerator $or.Features $matchedStyle $nr.F0 $draw.Uniform $draw.Harmonic $draw.Extra -TokenDurations $nr.Durations -LevelMode Live -LevelRecords $rec
 $states=[Collections.Generic.Dictionary[string,object]]::new([StringComparer]::Ordinal);foreach($r in $rec){$states.Add($r.Name,$r)};if($states.Count -ne 48){throw 'Missing states'}
 $targetField=[AnatomyProbe]::Local($or.Features,$nr.Features,$first,$count)
 $shared=Read-OfflineArray "$priorPath/held-$place-temporal.bin" ([float]) 3072
 $rot=Read-OfflineArray "$priorPath/transport-$place-raw.bin" ([float]) 3072
 $arms=[ordered]@{Baseline=$or.Features;TargetLocal=$targetField;FullNasal=$nr.Features;Shared=[AnatomyProbe]::Move($or.Features,$first,$count,$shared,1);TransportRaw=[AnatomyProbe]::Move($or.Features,$first,$count,$rot,1);Shuffle=[AnatomyProbe]::Move($or.Features,$first,$count,[AnatomyProbe]::Shuffle($rot,123),1)}
 foreach($name in @('D','F0','N','Style','Oral','Nasal')){$arr=switch($name){'D'{,$nr.Durations};'F0'{,$nr.F0};'N'{,$nr.N};'Style'{,$matchedStyle};'Oral'{,$or.Features};'Nasal'{,$nr.Features}};Write-OfflineArray "$Destination/$id-$name.bin" $arr}
 $targetPcm=Invoke-OfflineGenerator $targetField $matchedStyle $nr.F0 $draw.Uniform $draw.Harmonic $draw.Extra -TokenDurations $nr.Durations -LevelMode Supplied -SuppliedLevels $states
 $targetBands=[AnatomyProbe]::Bands($targetPcm,$first*300,$end*300)
 foreach($name in $arms.Keys){$pcm=switch($name){'Baseline'{,$basePcm};'TargetLocal'{,$targetPcm};default{,(Invoke-OfflineGenerator $arms[$name] $matchedStyle $nr.F0 $draw.Uniform $draw.Harmonic $draw.Extra -TokenDurations $nr.Durations -LevelMode Supplied -SuppliedLevels $states)}}
 $file="$Destination/$id-$name.wav";Write-OfflineWave $file $pcm
 [pscustomobject]@{Case=$id;Oral=$pair[0];Nasal=$pair[1];OralPhones=$op;NasalPhones=$np;Place=$place;First=$first;Count=$count;Arm=$name;BandErrorDb=[AnatomyProbe]::Distance([AnatomyProbe]::Bands($pcm,$first*300,$end*300),$targetBands);LocalSNR=[AnatomyProbe]::SNR($targetPcm,$pcm,$first*300,$end*300);Hash=(Get-FileHash $file).Hash}|Export-Csv "$Destination/matched.csv" -Append
 }
 "Completed $($pair[0]) -> $($pair[1])"
}
