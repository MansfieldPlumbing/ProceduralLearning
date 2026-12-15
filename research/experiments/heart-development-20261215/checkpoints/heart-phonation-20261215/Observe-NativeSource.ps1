#requires -Version 7.7
param([int[]]$Ids=(1..9),[string]$Destination="$PSScriptRoot/stock-native",[string]$Closure="$PSScriptRoot/reference")
$ErrorActionPreference='Stop'
$stock='/mnt/data/stock-oracle-20261215'
. "$stock/host/tools/Invoke-KokoroPrecomputedDecoder.ps1" -Mode Library -CompiledAssembly "$stock/prior/lib/Kokoro.OfflineRender.dll" -Threads 4 -Seed 17
$null=[IO.Directory]::CreateDirectory($Destination)
if((Get-FileHash "$Closure/manifest.csv").Hash -cne (Get-Content "$Closure/manifest.sha256" -Raw).Trim()){throw 'Manifest changed'}
foreach($case in Import-Csv "$Closure/manifest.csv"|Where-Object{[int]$_.Id -in $Ids}){
 $id=$case.Id;$row=Import-Csv "$Closure/$id-capture.csv";$m=[int]$row.Ticks;$first=[int]$row.First;$count=[int]$row.Count;$end=$first+$count
 $d=Read-OfflineArray "$Closure/$id-D.bin" ([int]) ($case.VPhones.Length+2)
 if(Test-Path "$Destination/$id-observation.csv"){throw 'Refusing overwrite'}
 foreach($name in @('Oral','Voiced','Nasal')){
  if($name -eq 'Voiced'){$actualD=$d;$m=[int]$row.Ticks;$f=Read-OfflineArray "$Closure/$id-F0.bin" ([float]) $m;$n=Read-OfflineArray "$Closure/$id-N.bin" ([float]) $m}
  else{$phones=if($name -eq 'Oral'){$case.UPhones}else{$case.NPhones};$r=Invoke-OfflineSpeech -Phonemes $phones -Voice af_heart -SkipDecoder -SkipGenerator;$f=$r.F0;$n=$r.N;$actualD=$r.Durations}
  $first=0;for($i=0;$i -lt [int]$case.Token;$i++){$first+=2*$actualD[$i]};$count=2*$actualD[[int]$case.Token];$end=$first+$count;$m=2*($actualD|Measure-Object -Sum).Sum
  if($f.Length -ne $m -or $n.Length -ne $m -or $first -lt 4 -or $end+4 -gt $m){throw 'extent'}
  Write-OfflineArray "$Destination/$id-$name-D.bin" $actualD
  Write-OfflineArray "$Destination/$id-$name-F0.bin" $f;Write-OfflineArray "$Destination/$id-$name-N.bin" $n
  foreach($region in @(@('Anticipation',($first-4),4),@('Closure',$first,$count),@('Release',$end,4))){$a=[int]$region[1];$b=$a+[int]$region[2]-1;$p=$f[$a..$b];$v=$n[$a..$b];[pscustomobject]@{Id=$id;Split=$case.Split;Place=$case.Place;Symbol=$name;Region=$region[0];Ticks=$p.Count;Active=@($p|Where-Object{$_ -gt 10}).Count;MeanF0=($p|Measure-Object -Average).Average;MinF0=($p|Measure-Object -Minimum).Minimum;MaxF0=($p|Measure-Object -Maximum).Maximum;MeanN=($v|Measure-Object -Average).Average}|Export-Csv "$Destination/$id-observation.csv" -Append}
  Write-Host "Observed $id $name"
 }
}
