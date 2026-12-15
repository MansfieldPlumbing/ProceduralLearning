#requires -Version 7.7
param([string]$Package='/mnt/data/phonics-direct',[string]$Runtime='/mnt/data/heart-runtime-20261215/portable')
$ErrorActionPreference='Stop'
. "$Runtime/tools/Invoke-KokoroGeneratorOnly.ps1" -Mode Library -CompiledAssembly "$Runtime/Kokoro.OfflineRender.dll" -Threads 4 -Seed 17
. "$Package/Sum.ps1"
. "$Package/Operations.ps1"
. "$Package/HeartScore.ps1"
. "$Package/PhaseGesture.ps1"
$endingPronounce=[Reflection.Assembly]::LoadFrom("$Runtime/Phonemizer.dll").GetType('CoreDriver',$true).GetMethod('Run').CreateDelegate([Func[string,object]])
$endingBank=Open-Operations "$Package/Operations.bin";$endingScore=Open-HeartScore "$Package/HeartScore.bin";$endingCode=[IO.File]::ReadAllBytes("$Package/control.bin")
$endingDest=Join-Path $PSScriptRoot 'ending';$null=[IO.Directory]::CreateDirectory($endingDest)
# Predeclared challenge panel. Always last /n/, not selected from render outcomes.
$endingTexts=@('He flew the plane.','We heard the thin tin.','The train will stop.','The paint was wet.','She saw two planes.','The train is late.')
function Measure-EndingRms([float[]]$pcm,[int]$first,[int]$last){$first=[math]::Max(0,$first);$last=[math]::Min($last,$pcm.Length);if($last -le $first){return [double]::NaN};$z=0.0;for($j=$first;$j -lt $last;$j++){$z+=[double]$pcm[$j]*$pcm[$j]};10*[math]::Log10([math]::Max(1e-20,$z/($last-$first)))}
function Measure-EndingSNR([float[]]$a,[float[]]$b,[int]$first,[int]$last){$last=[math]::Min($last,$a.Length);if($last -le $first){return [double]::NaN};$signal=0.0;$errorEnergy=0.0;for($j=$first;$j -lt $last;$j++){$d=[double]$a[$j]-$b[$j];$signal+=[double]$a[$j]*$a[$j];$errorEnergy+=$d*$d};10*[math]::Log10([math]::Max(1e-30,$signal)/[math]::Max(1e-30,$errorEnergy))}
$endingId=0
foreach($sentence in $endingTexts){$endingId++;try{
 $result=$endingPronounce.Invoke($sentence);$phones=[string]$result.KokoroPhones;if(!$result.Complete){throw 'Incomplete phonemization'}
 $score=Invoke-HeartScore $endingScore $phones;$ticks=$score.F.Length;$seq='^'+$phones+'$';$token=$seq.LastIndexOf([char]'n');if($token -lt 0){throw 'No /n/ in actual phonemes'}
 $first=0;for($i=0;$i -lt $token;$i++){$first+=2*$score.D[$i]};$count=2*$score.D[$token];$last=$first+$count
 $field=New-Field $endingBank $phones $score 10;$candidate=[float[]]$field.Clone();Add-PhaseGesture $candidate $ticks $first $count $endingCode
 $style=(Read-OfflineVoiceRow af_heart $phones.Length).Acoustic;$draw=New-OfflineDraws ($ticks*300)
 $records=[Collections.Generic.List[OfflineLevelRecord]]::new()
 $pcm0=Invoke-OfflineGenerator $field $style ([float[]]$score.F) $draw.Uniform $draw.Harmonic $draw.Extra -TokenDurations $score.D -LevelMode Live -LevelRecords $records
 $state=[Collections.Generic.Dictionary[string,object]]::new([StringComparer]::Ordinal);foreach($record in $records){$state.Add($record.Name,$record)};if($state.Count -ne 48){throw 'Site count'}
 $pcmSelf=Invoke-OfflineGenerator $field $style ([float[]]$score.F) $draw.Uniform $draw.Harmonic $draw.Extra -TokenDurations $score.D -LevelMode Supplied -SuppliedLevels $state
 $replaySNR=Measure-EndingSNR $pcm0 $pcmSelf 0 $pcm0.Length
 $pcmLive=Invoke-OfflineGenerator $candidate $style ([float[]]$score.F) $draw.Uniform $draw.Harmonic $draw.Extra -TokenDurations $score.D -LevelMode Live
 $pcmFixed=Invoke-OfflineGenerator $candidate $style ([float[]]$score.F) $draw.Uniform $draw.Harmonic $draw.Extra -TokenDurations $score.D -LevelMode Supplied -SuppliedLevels $state
 foreach($arm in 'Baseline','RepairLive','RepairFixed'){
  $pcm=switch($arm){'Baseline'{,$pcm0};'RepairLive'{,$pcmLive};'RepairFixed'{,$pcmFixed}};$pcm=[float[]]$pcm
  $wav="$endingDest/$endingId-$arm.wav";Write-OfflineWave $wav $pcm
  [pscustomobject]@{Id=$endingId;Text=$sentence;Phones=$phones;Previous=[string]$seq[$token-1];Next=[string]$seq[$token+1];OriginalGuard=($phones -cmatch 'An [?.]$');Arm=$arm;StartTick=$first;EndTick=$last;N_RmsDb=Measure-EndingRms $pcm ($first*300) ($last*300);Next4TicksRmsDb=Measure-EndingRms $pcm ($last*300) (($last+4)*300);PrefixSNR=Measure-EndingSNR $pcm0 $pcm 0 ([math]::Max(0,($first-8)*300));WholeSNR=Measure-EndingSNR $pcm0 $pcm 0 $pcm.Length;SelfReplaySNR=$replaySNR;Hash=(Get-FileHash $wav).Hash;Status='Rendered';Error=''} | Export-Csv "$PSScriptRoot/ending.csv" -Append
 }
 "Rendered $endingId $sentence [$phones]"
}catch{[pscustomobject]@{Id=$endingId;Text=$sentence;Phones=$phones;Previous='';Next='';OriginalGuard='';Arm='';StartTick='';EndTick='';N_RmsDb='';Next4TicksRmsDb='';PrefixSNR='';WholeSNR='';SelfReplaySNR='';Hash='';Status='Rejected';Error=$_.Exception.Message}|Export-Csv "$PSScriptRoot/ending.csv" -Append;"Rejected $endingId $($_.Exception.Message)"}}
