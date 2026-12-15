param([string]$Package=$PSScriptRoot,[string]$LocalRepo='C:/Dev/Kokoroku')
. "$LocalRepo/tools/experiments/acoustic-progression-20261215/Open-Decoder.ps1"
. "$Package/PhaseGesture.ps1"
$control=[IO.File]::ReadAllBytes("$Package/control.bin")
Assert-Artifact "$Package/control.bin" '2AA3FD177E38113BB75F53B7DC5592B39C30159AFC6F1A3D8C49EB152AE0C651'
foreach($which in 1..6){
 $stem="$Package/direct/$which"
 $meta=Get-Content "$stem.json" -Raw|ConvertFrom-Json
 $draw=New-OfflineDraws ($meta.F0.Count*300)
 Write-OfflineArray "$stem.uniform" $draw.Uniform
 Write-OfflineArray "$stem.harmonic" $draw.Harmonic
 Write-OfflineArray "$stem.extra" $draw.Extra
 $x=Read-OfflineArray "$stem-10.bin" ([float]) ($meta.F0.Count*512)
 if(Add-HeartEnding $x $meta.Phones $meta.Durations $control){
  Write-OfflineArray "$stem-repair.bin" $x
  $pcm=Invoke-OfflineGenerator $x ([float[]]$meta.Style) ([float[]]$meta.F0) $draw.Uniform $draw.Harmonic $draw.Extra
  Write-OfflineWave "$stem-repair.wav" $pcm
 }
}
