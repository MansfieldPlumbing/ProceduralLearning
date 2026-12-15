#requires -Version 7.7
param([string]$Destination="$PSScriptRoot/output",[int[]]$Ids=(1..9))
$ErrorActionPreference='Stop'
$stock='/mnt/data/stock-oracle-20261215';$runtime='/mnt/data/heart-runtime-20261215/portable'
. "$stock/host/tools/Invoke-KokoroPrecomputedDecoder.ps1" -Mode Library -CompiledAssembly "$stock/prior/lib/Kokoro.OfflineRender.dll" -Threads 4 -Seed 17
Add-Type -Path "$PSScriptRoot/Temporal.cs"
$pronounce=[Reflection.Assembly]::LoadFrom("$runtime/Phonemizer.dll").GetType('CoreDriver',$true).GetMethod('Run').CreateDelegate([Func[string,object]])
$null=[IO.Directory]::CreateDirectory($Destination)
$panel=@(@('Fit',0,'Say cap again.','Say cab again.','Say cam again.'),@('Fit',0,'Say rip again.','Say rib again.','Say rim again.'),@('Fit',1,'Say bet again.','Say bed again.','Say Ben again.'),@('Fit',1,'Say beat again.','Say bead again.','Say bean again.'),@('Fit',2,'Say back again.','Say bag again.','Say bang again.'),@('Fit',2,'Say Rick again.','Say rig again.','Say ring again.'),@('Test',0,'Say lap.','Say lab.','Say lamb.'),@('Test',1,'Say late softly.','Say laid softly.','Say lane softly.'),@('Test',2,'Say tuck aloud.','Say tug aloud.','Say tongue aloud.'))
$cases=for($i=0;$i -lt $panel.Count;$i++){
 $p=$panel[$i];$x=@(2..4|ForEach-Object{$pronounce.Invoke($p[$_])});if(@($x|Where-Object{!$_.Complete}).Count){throw "Incomplete $($p[2])"};$a=[string]$x[0].KokoroPhones;$b=[string]$x[1].KokoroPhones;$c=[string]$x[2].KokoroPhones
 if($a.Length -ne $b.Length -or $b.Length -ne $c.Length){throw "Length $a $b $c"};$diff=@(0..($a.Length-1)|Where-Object{$a[$_] -cne $b[$_] -or $b[$_] -cne $c[$_]});if($diff.Count -ne 1 -or [string]$a[$diff[0]] -cne @('p','t','k')[$p[1]] -or [string]$b[$diff[0]] -cne @('b','d','ɡ')[$p[1]] -or [string]$c[$diff[0]] -cne @('m','n','ŋ')[$p[1]]){throw "Not minimal $a $b $c"}
 [pscustomobject]@{Id=$i+1;Split=$p[0];Place=$p[1];Unvoiced=$p[2];Voiced=$p[3];Nasal=$p[4];UPhones=$a;VPhones=$b;NPhones=$c;Token=$diff[0]+1}
}
$cases|Export-Csv "$Destination/manifest.csv";(Get-FileHash "$Destination/manifest.csv").Hash|Set-Content "$Destination/manifest.sha256"
foreach($case in $cases|Where-Object{$_.Id -in $Ids}){
 $id=$case.Id;if(Test-Path "$Destination/$id-capture.csv"){throw "Already captured $id"}
 $vr=Invoke-OfflineSpeech -Phonemes $case.VPhones -Voice af_heart -SkipGenerator
 $ur=Invoke-OfflineSpeech -Phonemes $case.UPhones -Voice af_heart -SuppliedDurations $vr.Durations -SuppliedF0 $vr.F0 -SuppliedN $vr.N -SkipGenerator
 $nr=Invoke-OfflineSpeech -Phonemes $case.NPhones -Voice af_heart -SuppliedDurations $vr.Durations -SuppliedF0 $vr.F0 -SuppliedN $vr.N -SkipGenerator
 $m=$vr.F0.Length;$first=0;for($i=0;$i -lt $case.Token;$i++){$first+=2*$vr.Durations[$i]};$count=2*$vr.Durations[$case.Token];$end=$first+$count
 if($vr.Features.Length -ne 512*$m -or $ur.Features.Length -ne 512*$m -or $nr.Features.Length -ne 512*$m -or $vr.Durations.Count -ne $case.VPhones.Length+2){throw 'Field shape'}
 foreach($name in @('D','F0','N','Style','Unvoiced','Voiced','Nasal')){$arr=switch($name){'D'{,$vr.Durations};'F0'{,$vr.F0};'N'{,$vr.N};'Style'{,$vr.AcousticStyle};'Unvoiced'{,$ur.Features};'Voiced'{,$vr.Features};'Nasal'{,$nr.Features}};Write-OfflineArray "$Destination/$id-$name.bin" $arr}
 if($case.Split -eq 'Fit'){Write-OfflineArray "$Destination/$id-voice.bin" ([TemporalNasal]::Acquire($ur.Features,$vr.Features,$first,$count));Write-OfflineArray "$Destination/$id-nasal.bin" ([TemporalNasal]::Acquire($vr.Features,$nr.Features,$first,$count))}
 [pscustomobject]@{Id=$id;Split=$case.Split;Place=$case.Place;First=$first;Count=$count;Ticks=$m}|Export-Csv "$Destination/$id-capture.csv"
 "Captured $id $($case.UPhones) / $($case.VPhones) / $($case.NPhones) ticks=$m first=$first count=$count"
}
