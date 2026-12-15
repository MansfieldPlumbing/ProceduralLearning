param([string]$lessonRoot=$PSScriptRoot,[string]$Trial='replayed',[string]$LocalRepo)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/Operations.ps1"
. "$PSScriptRoot/HeartScore.ps1"
$ops=Open-Operations "$lessonRoot/Operations.bin"
$retained=Open-HeartScore "$lessonRoot/HeartScore.bin"
$dest=(New-Item -ItemType Directory "$lessonRoot/$Trial").FullName
if($LocalRepo){. "$LocalRepo/tools/experiments/acoustic-progression-20261215/Open-Decoder.ps1"}
$examId=0
foreach($line in (Get-Content "$lessonRoot/exam.txt")){
 $examId++
 if($LocalRepo){
  $answer=$pronounce.Invoke($line)
  if(!$answer.Complete){throw $line}
  $phones=$answer.KokoroPhones
  $phones|Set-Content "$dest/$examId.txt"
  $style=(Read-OfflineVoiceRow af_heart $phones.Length).Acoustic
 }else{$phones=Get-Content "$lessonRoot/direct/$examId.txt"}
 foreach($depth in 10,1,6){
  $timer=[Diagnostics.Stopwatch]::StartNew()
  $score=Invoke-HeartScore $retained $phones
  $x=New-Field $ops $phones $score $depth
  $timer.Stop()
  $file="$dest/$examId-$depth"
  $buf=[byte[]]::new(4*$x.Length);[Buffer]::BlockCopy($x,0,$buf,0,$buf.Length)
  [IO.File]::WriteAllBytes("$file.bin",$buf)
  $hash=(Get-FileHash "$file.bin").Hash
  if(!$LocalRepo -and $hash -ne (Get-FileHash "$lessonRoot/direct/$examId-$depth.bin").Hash){throw "Mismatch $file"}
  [pscustomobject]@{Id=$examId;Depth=$depth;Frames=$score.F.Length;Ms=$timer.Elapsed.TotalMilliseconds;Hash=$hash}|Export-Csv "$dest/results.csv" -Append
  "$examId $depth $phones $($timer.Elapsed.TotalMilliseconds)"
  if($LocalRepo){
   if($depth -eq 10){
    @{Text=$line;Phones=$phones;Durations=$score.D;F0=$score.F;N=$score.N;Style=$style}|ConvertTo-Json|Set-Content "$dest/$examId.json"
   }
   $draw=New-OfflineDraws ($score.F.Length*300)
   $pcm=Invoke-OfflineGenerator $x $style $score.F $draw.Uniform $draw.Harmonic $draw.Extra
   Write-OfflineWave "$file.wav" $pcm
  }
 }
}

