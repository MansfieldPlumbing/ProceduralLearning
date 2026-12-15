#requires -Version 7.7
param([string]$Package='/mnt/data/phonics-direct',[string]$Runtime='/mnt/data/heart-runtime-20261215/portable',[int[]]$Ids=@(1,2,6),[switch]$NoRender)
$ErrorActionPreference='Stop'
if(!$NoRender){. "$Runtime/tools/Invoke-KokoroGeneratorOnly.ps1" -Mode Library -CompiledAssembly "$Runtime/Kokoro.OfflineRender.dll" -Threads 4}
. "$Package/Sum.ps1"
. "$Package/Operations.ps1"
Add-Type -Path "$PSScriptRoot/Transition.cs"
$exact=Open-Operations "$PSScriptRoot/ExactPair.bin"
$geom=Open-Operations "$PSScriptRoot/Delta64.bin"
$proto=[Collections.Generic.Dictionary[char,float[]]]::new()
foreach($key in $exact.Keys){if($key.StartsWith('P0',[StringComparison]::Ordinal)){
 $a=$exact[$key];$b=$exact['P1'+$key[2]];$v=[float[]]::new(512);for($c=0;$c -lt 512;$c++){$v[$c]=([float]($a[$c]+$b[$c]))*0.5};$proto.Add($key[2],$v)
}}
$proto.Add([char]'#',[float[]]::new(512))
$rd=[IO.BinaryReader]::new([IO.File]::OpenRead("$PSScriptRoot/Delta64-geometry.bin"));try{$geometryMode=$rd.ReadString();$k=$rd.ReadInt32();$width=$rd.ReadInt32();$centers=[float[][]]::new($k);for($i=0;$i -lt $k;$i++){$v=[float[]]::new($width);[Buffer]::BlockCopy($rd.ReadBytes(4*$width),0,$v,0,4*$width);$centers[$i]=$v}}finally{$rd.Dispose()}
$map=[Collections.Generic.Dictionary[string,string]]::new([StringComparer]::Ordinal)
function New-TransitionField([string]$phones,$score,[string]$arm){
 $keys=Get-Bearings $phones $score;$m=$keys.Count;$out=[float[]]::new(512*$m);$novel=0
 for($t=0;$t -lt $m;$t++){
  if(!$exact.ContainsKey($keys[$t][0])){throw "unknown base $($keys[$t][0])"}
  for($j=0;$j -lt 10;$j++){
   $key=$keys[$t][$j];$v=$exact[$key]
   if($j -ge 8 -and ($arm -eq 'Delta64' -or ($arm -eq 'Hybrid' -and !$v))){
    if(!$map.ContainsKey($key)){$bearing=[TransitionStudy]::Bearing($proto,$key.Substring(2),$geometryMode);if($null -ne $bearing){$map.Add($key,$key.Substring(0,2)+':'+[TransitionStudy]::Nearest($bearing,$centers))}}
    if($map.ContainsKey($key)){$v=$geom[$map[$key]];if(!$exact.ContainsKey($key)){$novel++}}
   }
   if($v){$sumKernel.Invoke($out,$v,$m,$t)}
  }
 }
 [pscustomobject]@{Field=$out;NovelUses=$novel}
}
function Measure-Field([float[]]$a,[float[]]$b){$s=0.0;for($i=0;$i -lt $a.Length;$i++){$d=[double]$a[$i]-$b[$i];$s+=$d*$d};[math]::Sqrt($s/$a.Length)}
$dest=Join-Path $PSScriptRoot 'auditions';$null=[IO.Directory]::CreateDirectory($dest)
$rows=foreach($id in $Ids){
 $stem="$Package/direct/$id";$s=Get-Content "$stem.json" -Raw|ConvertFrom-Json;$score=@{D=$s.Durations;F=$s.F0;N=$s.N};$m=$score.F.Length
 $bytes=[IO.File]::ReadAllBytes("$Package/phonicsControl/$id-Fused.bin");$target=[float[]]::new(512*$m);[Buffer]::BlockCopy($bytes,0,$target,0,$bytes.Length)
 if(!$NoRender){$u=Read-OfflineArray "$stem.uniform" ([float]) 9;$harmonicDraw=Read-OfflineArray "$stem.harmonic" ([float]) (9*300*$m);$e=Read-OfflineArray "$stem.extra" ([float]) (300*$m)}
 foreach($arm in 'ExactPair','Delta64','Hybrid'){
  try{$clock=[Diagnostics.Stopwatch]::StartNew();$r=New-TransitionField $s.Phones $score $arm;$fieldMs=$clock.Elapsed.TotalMilliseconds;$rmse=Measure-Field $r.Field $target;$clock.Restart();$wav='';$renderMs=0
   if(!$NoRender){$pcm=Invoke-OfflineGenerator $r.Field ([float[]]$s.Style) ([float[]]$score.F) $u $harmonicDraw $e;$renderMs=$clock.Elapsed.TotalMilliseconds;$wav="$dest/$id-$arm.wav";Write-OfflineWave $wav $pcm}
   [pscustomobject]@{Id=$id;Arm=$arm;Frames=$m;NovelUses=$r.NovelUses;FieldRMSE=$rmse;FieldMs=$fieldMs;RenderMs=$renderMs;Wav=$wav;Status='OK'}
  }catch{[pscustomobject]@{Id=$id;Arm=$arm;Frames=$m;NovelUses=0;FieldRMSE='';FieldMs=0;RenderMs=0;Wav='';Status=$_.Exception.Message}}
 }
}
$rows|Export-Csv "$PSScriptRoot/auditions.csv" -NoTypeInformation;$rows|Format-Table
