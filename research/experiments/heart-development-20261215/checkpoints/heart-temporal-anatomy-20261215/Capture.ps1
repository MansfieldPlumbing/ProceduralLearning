#requires -Version 7.7
param([string]$Destination="$PSScriptRoot/output",[int[]]$Ids=(1..9))
$ErrorActionPreference='Stop'
$stock='/mnt/data/stock-oracle-20261215';$runtime='/mnt/data/heart-runtime-20261215/portable'
. "$stock/host/tools/Invoke-KokoroPrecomputedDecoder.ps1" -Mode Library -CompiledAssembly "$stock/prior/lib/Kokoro.OfflineRender.dll" -Threads 4 -Seed 17
Add-Type -Path "$PSScriptRoot/Temporal.cs"
$pronounce=[Reflection.Assembly]::LoadFrom("$runtime/Phonemizer.dll").GetType('CoreDriver',$true).GetMethod('Run').CreateDelegate([Func[string,object]])
$null=[IO.Directory]::CreateDirectory($Destination)
$panel=@(@('Fit',0,'Say cab again.','Say cam again.'),@('Fit',0,'Say rib again.','Say rim again.'),@('Fit',1,'Say bead again.','Say bean again.'),@('Fit',1,'Say bid again.','Say bin again.'),@('Fit',2,'Say bag again.','Say bang again.'),@('Fit',2,'Say rig again.','Say ring again.'),@('Test',0,'Say rub now.','Say rum now.'),@('Test',1,'Say pad now.','Say pan now.'),@('Test',2,'Say sag now.','Say sang now.'))
$cases=for($i=0;$i -lt $panel.Count;$i++){
 $pair=$panel[$i];$oral=$pronounce.Invoke($pair[2]);$nasal=$pronounce.Invoke($pair[3]);if(!$oral.Complete -or !$nasal.Complete){throw "Incomplete $($pair[2])"}
 $op=[string]$oral.KokoroPhones;$np=[string]$nasal.KokoroPhones
 if($op.Length -ne $np.Length){throw "Length $op $np"};$diff=@(0..($op.Length-1)|Where-Object{$op[$_] -cne $np[$_]});if($diff.Count -ne 1 -or [string]$op[$diff[0]] -cne @('b','d','ɡ')[$pair[1]] -or [string]$np[$diff[0]] -cne @('m','n','ŋ')[$pair[1]]){throw "Not minimal $op $np"}
 [pscustomobject]@{Id=$i+1;Split=$pair[0];Place=$pair[1];Oral=$pair[2];Nasal=$pair[3];OralPhones=$op;NasalPhones=$np;Token=$diff[0]+1}
}
$cases|Export-Csv "$Destination/manifest.csv" -NoTypeInformation
(Get-FileHash "$Destination/manifest.csv").Hash|Set-Content "$Destination/manifest.sha256"
foreach($case in $cases|Where-Object{$_.Id -in $Ids}){
 $id=$case.Id;if(Test-Path "$Destination/$id-capture.csv"){throw "Already captured $id"}
 $nr=Invoke-OfflineSpeech -Phonemes $case.NasalPhones -Voice af_heart -SkipGenerator
 $or=Invoke-OfflineSpeech -Phonemes $case.OralPhones -Voice af_heart -SuppliedDurations $nr.Durations -SuppliedF0 $nr.F0 -SuppliedN $nr.N -SkipGenerator
 $m=$nr.F0.Length;$first=0;for($i=0;$i -lt $case.Token;$i++){$first+=2*$nr.Durations[$i]};$count=2*$nr.Durations[$case.Token];$end=$first+$count
 if($nr.Features.Length -ne 512*$m -or $or.Features.Length -ne 512*$m -or $nr.Durations.Count -ne $case.NasalPhones.Length+2){throw 'Field shape'}
 foreach($name in @('D','F0','N','Style','Oral','Nasal')){$arr=switch($name){'D'{,$nr.Durations};'F0'{,$nr.F0};'N'{,$nr.N};'Style'{,$nr.AcousticStyle};'Oral'{,$or.Features};'Nasal'{,$nr.Features}};Write-OfflineArray "$Destination/$id-$name.bin" $arr}
 $a=[TemporalNasal]::Energy($or.Features,$nr.Features,0,$first-4);$b=[TemporalNasal]::Energy($or.Features,$nr.Features,$first-4,$first);$c=[TemporalNasal]::Energy($or.Features,$nr.Features,$first,$end);$d=[TemporalNasal]::Energy($or.Features,$nr.Features,$end,$end+4);$e=[TemporalNasal]::Energy($or.Features,$nr.Features,$end+4,$m)
 if($case.Split -eq 'Fit'){$v=[TemporalNasal]::Acquire($or.Features,$nr.Features,$first,$count);Write-OfflineArray "$Destination/$id-direction.bin" $v}
 [pscustomobject]@{Id=$id;Split=$case.Split;Place=$case.Place;First=$first;Count=$count;Ticks=$m;Earlier=$a;Anticipation=$b;Closure=$c;Release=$d;Later=$e;OutsideFraction=($a+$b+$d+$e)/($a+$b+$c+$d+$e)}|Export-Csv "$Destination/$id-capture.csv"
 "Captured $id $($case.OralPhones) -> $($case.NasalPhones) ticks=$m first=$first count=$count"
}
