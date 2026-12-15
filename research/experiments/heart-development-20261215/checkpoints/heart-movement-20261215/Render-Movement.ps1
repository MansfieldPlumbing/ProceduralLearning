#requires -Version 7.7
param([string]$Package='/mnt/data/phonics-direct',[string]$Runtime='/mnt/data/heart-runtime-20261215/portable')
$ErrorActionPreference='Stop'
. "$Runtime/tools/Invoke-KokoroGeneratorOnly.ps1" -Mode Library -CompiledAssembly "$Runtime/Kokoro.OfflineRender.dll" -Threads 4 -Seed 17
. "$Package/Sum.ps1"
. "$Package/Operations.ps1"
$base=Open-Operations "$PSScriptRoot/Depth6.bin";$exact=Open-Operations "$PSScriptRoot/Exact10.bin"
$proto=[Collections.Generic.Dictionary[char,float[]]]::new();foreach($k in $base.Keys){if($k.StartsWith('P0',[StringComparison]::Ordinal)){$a=$base[$k];$b=$base['P1'+$k[2]];$v=[float[]]::new(512);for($c=0;$c -lt 512;$c++){$v[$c]=([float]($a[$c]+$b[$c]))*0.5};$proto.Add($k[2],$v)}};$proto.Add([char]'#',[float[]]::new(512))
$rd=[IO.BinaryReader]::new([IO.File]::OpenRead("$PSScriptRoot/Movement.bin"));try{$motionMode=$rd.ReadString();$motionShared=$rd.ReadBoolean();$motionDiagonal=$rd.ReadBoolean();$motionWidth=$rd.ReadInt32();$n=$rd.ReadInt32();$motionBeta=[float[]]::new($n);[Buffer]::BlockCopy($rd.ReadBytes(4*$n),0,$motionBeta,0,4*$n)}finally{$rd.Dispose()}
if($motionMode -cne 'Delta' -or $motionShared -or !$motionDiagonal -or $motionWidth -ne 16 -or $n -ne 8192){throw 'Unexpected selected motion'}
function New-MovementField([string]$phones,$score){
 $keys=Get-Bearings $phones $score;$m=$keys.Count;$out=New-Field $base $phones $score 6
 for($t=0;$t -lt $m;$t++){
  $a=$keys[$t][6];$b=$keys[$t][7];$l=8*($t%2)+[int]::Parse($a.Substring($a.Length-1));$r=8*($t%2)+4+[int]::Parse($b.Substring($b.Length-1));$p=$proto[$keys[$t][0][2]];$av=$proto[$a[2]];$bv=$proto[$b[2]];if(!$p -or !$av -or !$bv){continue}
  for($c=0;$c -lt 512;$c++){$motionUniform=[double]$av[$c]-$p[$c];$w=[double]$bv[$c]-$p[$c];$out[$c*$m+$t]+=[float]($motionBeta[$c*16+$l]*$motionUniform+$motionBeta[$c*16+$r]*$w)}
 }
 return ,$out
}
function Measure-RMSE([float[]]$a,[float[]]$b){$z=0.0;for($i=0;$i -lt $a.Length;$i++){$d=[double]$a[$i]-$b[$i];$z+=$d*$d};[math]::Sqrt($z/$a.Length)}
$dest=Join-Path $PSScriptRoot 'audio';$null=[IO.Directory]::CreateDirectory($dest)
foreach($id in 1,2,3,6){
 $stem="$Package/direct/$id";$s=Get-Content "$stem.json" -Raw|ConvertFrom-Json;$score=@{D=$s.Durations;F=$s.F0;N=$s.N};$m=$s.F0.Count
 $target=Read-OfflineArray "$Package/phonicsControl/$id-Fused.bin" ([float]) (512*$m)
 $motionUniform=Read-OfflineArray "$stem.uniform" ([float]) 9;$motionHarmonic=Read-OfflineArray "$stem.harmonic" ([float]) (9*300*$m);$motionExtra=Read-OfflineArray "$stem.extra" ([float]) (300*$m)
 foreach($arm in 'Depth6','Motion','Exact10','TeacherField'){
  $x=switch($arm){'Depth6'{New-Field $base $s.Phones $score 6};'Motion'{New-MovementField $s.Phones $score};'Exact10'{New-Field $exact $s.Phones $score 10};'TeacherField'{,$target}}
  $x=[float[]]$x;$rmse=Measure-RMSE $x $target;$watch=[Diagnostics.Stopwatch]::StartNew();$pcm=Invoke-OfflineGenerator $x ([float[]]$s.Style) ([float[]]$s.F0) $motionUniform $motionHarmonic $motionExtra;$ms=$watch.Elapsed.TotalMilliseconds
  $wav="$dest/$id-$arm.wav";Write-OfflineWave $wav $pcm
  [pscustomobject]@{Id=$id;Text=$s.Text;Arm=$arm;Ticks=$m;FieldRMSE=$rmse;RenderMs=$ms;Hash=(Get-FileHash $wav).Hash}|Export-Csv "$PSScriptRoot/render-movement.csv" -Append -NoTypeInformation
 }
 "Rendered $id"
}
