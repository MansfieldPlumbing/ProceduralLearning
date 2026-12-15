#requires -Version 7.7
param([string]$Package='/mnt/data/phonics-direct',[string]$Runtime='/mnt/data/heart-runtime-20261215/portable',[int[]]$Cases=@(1,2,3,4,5,6))
$ErrorActionPreference='Stop'
. "$Runtime/tools/Invoke-KokoroGeneratorOnly.ps1" -Mode Library -CompiledAssembly "$Runtime/Kokoro.OfflineRender.dll" -Threads 4 -Seed 17
. "$Package/Sum.ps1"
. "$Package/Operations.ps1"
. "$Package/HeartScore.ps1"
Add-Type -Path "$PSScriptRoot/Anatomy-Paired.cs"
$nasalBank=Open-Operations "$Package/Operations.bin";$nasalScore=Open-HeartScore "$Package/HeartScore.bin"
$nasalPronounce=[Reflection.Assembly]::LoadFrom("$Runtime/Phonemizer.dll").GetType('CoreDriver',$true).GetMethod('Run').CreateDelegate([Func[string,object]])
$nasalObs=[AnatomyObservations]::new()
foreach($id in 1..32){$stem="$Package/classroom/$id-Fused";$j=Get-Content "$stem.json" -Raw|ConvertFrom-Json;$x=Read-OfflineArray "$stem.bin" ([float]) (512*$j.F0.Length);$nasalObs.Observe($j.Phones,[int[]]$j.Durations,$x)}
$nasalDirs=[float[][]]::new(3);$nasalStatic=[float[][]]::new(3)
for($i=0;$i -lt 6;$i++){[pscustomobject]@{Phone=[string][AnatomyObservations]::Phones[$i];Tokens=$nasalObs.Tokens[$i];Counts=((0..5|ForEach-Object{$nasalObs.Counts[$i,$_]}) -join ';')}|Export-Csv "$PSScriptRoot/acquisition.csv" -Append}
for($i=0;$i -lt 3;$i++){$nasalDirs[$i]=$nasalObs.Direction($i,$true);$nasalStatic[$i]=$nasalObs.Direction($i,$false)}
for($i=0;$i -lt 3;$i++){for($j=$i+1;$j -lt 3;$j++){[pscustomobject]@{A=$i;B=$j;StaticCos=[AnatomyProbe]::Cos($nasalStatic[$i],$nasalStatic[$j]);TemporalCos=[AnatomyProbe]::Cos($nasalDirs[$i],$nasalDirs[$j])}|Export-Csv "$PSScriptRoot/geometry.csv" -Append}}
$nasalMoves=[float[][]]::new(3);$nasalTime=[float[][]]::new(3)
for($i=0;$i -lt 3;$i++){$a=($i+1)%3;$b=($i+2)%3;$nasalMoves[$i]=[AnatomyProbe]::Mean($nasalStatic[$a],$nasalStatic[$b]);$nasalTime[$i]=[AnatomyProbe]::Mean($nasalDirs[$a],$nasalDirs[$b]);$buf=[byte[]]::new(12288);[Buffer]::BlockCopy($nasalTime[$i],0,$buf,0,$buf.Length);[IO.File]::WriteAllBytes("$PSScriptRoot/held-$i-temporal.bin",$buf);[Buffer]::BlockCopy($nasalMoves[$i],0,$buf,0,$buf.Length);[IO.File]::WriteAllBytes("$PSScriptRoot/held-$i-static.bin",$buf)}
$nasalPanel=@(@('Say cab again.','Say cam again.',0),@('Say rib again.','Say rim again.',0),@('Say bead again.','Say bean again.',1),@('Say bid again.','Say bin again.',1),@('Say bag again.','Say bang again.',2),@('Say rig again.','Say ring again.',2))
$nasalDest="$PSScriptRoot/audio";$null=[IO.Directory]::CreateDirectory($nasalDest)
foreach($caseId in $Cases){$pair=$nasalPanel[$caseId-1];$place=[int]$pair[2];$oral=$nasalPronounce.Invoke($pair[0]);$nasal=$nasalPronounce.Invoke($pair[1]);if(!$oral.Complete -or !$nasal.Complete){throw 'Incomplete'};$op=[string]$oral.KokoroPhones;$np=[string]$nasal.KokoroPhones;if($op.Length -ne $np.Length){throw 'Nonminimal pair'};$diff=@(0..($op.Length-1)|Where-Object{$op[$_] -cne $np[$_]});if($diff.Count -ne 1 -or $op[$diff[0]] -cne [AnatomyObservations]::Phones[2*$place] -or $np[$diff[0]] -cne [AnatomyObservations]::Phones[2*$place+1]){throw 'Wrong minimal pair'}
 $token=$diff[0]+1;$score=Invoke-HeartScore $nasalScore $np;$m=$score.F.Length;$first=0;for($i=0;$i -lt $token;$i++){$first+=2*$score.D[$i]};$count=2*$score.D[$token];$last=$first+$count
 $oralField=New-Field $nasalBank $op $score 10;$nasalField=New-Field $nasalBank $np $score 10;$localTarget=[AnatomyProbe]::Local($oralField,$nasalField,$first,$count);$voiceStyle=(Read-OfflineVoiceRow af_heart $np.Length).Acoustic;$draw=New-OfflineDraws ($m*300)
 $rec=[Collections.Generic.List[OfflineLevelRecord]]::new();$basePcm=Invoke-OfflineGenerator $oralField $voiceStyle ([float[]]$score.F) $draw.Uniform $draw.Harmonic $draw.Extra -TokenDurations $score.D -LevelMode Live -LevelRecords $rec
 $states=[Collections.Generic.Dictionary[string,object]]::new([StringComparer]::Ordinal);foreach($r in $rec){$states.Add($r.Name,$r)};if($states.Count -ne 48){throw 'Missing states'}
 function Render-Anatomy([float[]]$field,[bool]$fixed){if($fixed){return ,(Invoke-OfflineGenerator $field $voiceStyle ([float[]]$score.F) $draw.Uniform $draw.Harmonic $draw.Extra -TokenDurations $score.D -LevelMode Supplied -SuppliedLevels $states)};return ,(Invoke-OfflineGenerator $field $voiceStyle ([float[]]$score.F) $draw.Uniform $draw.Harmonic $draw.Extra -TokenDurations $score.D -LevelMode Live)}
 $targetPcm=Render-Anatomy $localTarget $true;$liveTarget=Render-Anatomy $localTarget $false
 $startSample=$first*300;$endSample=$last*300;$prefix=[math]::Max(0,($first-8)*300);$releaseEnd=[math]::Min($basePcm.Length,$endSample+1200)
 $targetBands=[AnatomyProbe]::Bands($targetPcm,$startSample,$endSample);$liveBands=[AnatomyProbe]::Bands($liveTarget,$startSample,$endSample)
 $arms=[ordered]@{Baseline=$oralField;TargetLocal=$localTarget;FullNasal=$nasalField;OwnTemporal=[AnatomyProbe]::Move($oralField,$first,$count,$nasalDirs[$place],1);SharedStatic=[AnatomyProbe]::Move($oralField,$first,$count,$nasalMoves[$place],1);SharedTemporal=[AnatomyProbe]::Move($oralField,$first,$count,$nasalTime[$place],1);SharedHalf=[AnatomyProbe]::Move($oralField,$first,$count,$nasalTime[$place],.5);SharedReverse=[AnatomyProbe]::Move($oralField,$first,$count,$nasalTime[$place],-1);Shuffle1=[AnatomyProbe]::Move($oralField,$first,$count,[AnatomyProbe]::Shuffle($nasalTime[$place],123),1);Shuffle2=[AnatomyProbe]::Move($oralField,$first,$count,[AnatomyProbe]::Shuffle($nasalTime[$place],456),1);Shuffle3=[AnatomyProbe]::Move($oralField,$first,$count,[AnatomyProbe]::Shuffle($nasalTime[$place],789),1)}
 foreach($arm in $arms.Keys){foreach($norm in @('Fixed','Live')){if($norm -eq 'Live' -and $arm -notin @('Baseline','TargetLocal','FullNasal','SharedTemporal')){continue};$pcm=if($arm -eq 'Baseline'){,$basePcm}elseif($arm -eq 'TargetLocal'){if($norm -eq 'Fixed'){,$targetPcm}else{,$liveTarget}}else{Render-Anatomy $arms[$arm] ($norm -eq 'Fixed')};$pcm=[float[]]$pcm
 $bands=[AnatomyProbe]::Bands($pcm,$startSample,$endSample);$target=if($norm -eq 'Fixed'){,$targetPcm}else{,$liveTarget};$refBands=if($norm -eq 'Fixed'){,$targetBands}else{,$liveBands};$baseBands=[AnatomyProbe]::Bands($basePcm,$startSample,$endSample);$file="$nasalDest/$caseId-$arm-$norm.wav";Write-OfflineWave $file $pcm
 [pscustomobject]@{Case=$caseId;Oral=$pair[0];Nasal=$pair[1];OralPhones=$op;NasalPhones=$np;Place=$place;Start=$first;Count=$count;Arm=$arm;Normalization=$norm;BandErrorDb=[AnatomyProbe]::Distance($bands,$refBands);BaselineErrorDb=[AnatomyProbe]::Distance($baseBands,$refBands);LocalSNR=[AnatomyProbe]::SNR($target,$pcm,$startSample,$endSample);ReleaseSNR=[AnatomyProbe]::SNR($target,$pcm,$endSample,$releaseEnd);PrefixExact=[AnatomyProbe]::Prefix($basePcm,$pcm,$prefix);PrefixSamples=$prefix;Bands=($bands -join ';');Hash=(Get-FileHash $file).Hash}|Export-Csv "$PSScriptRoot/nasal-$caseId.csv" -Append
 }};"Rendered pair $caseId $op -> $np ($count ticks)"
}
