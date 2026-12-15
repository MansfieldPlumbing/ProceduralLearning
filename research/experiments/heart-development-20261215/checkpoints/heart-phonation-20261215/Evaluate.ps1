#requires -Version 7.7
param([int[]]$Ids=@(7,8,9),[string]$Destination="$PSScriptRoot/output",[string]$Closure="$PSScriptRoot/reference")
$ErrorActionPreference='Stop'
$stock='/mnt/data/stock-oracle-20261215'
. "$stock/host/tools/Invoke-KokoroPrecomputedDecoder.ps1" -Mode Library -CompiledAssembly "$stock/prior/lib/Kokoro.OfflineRender.dll" -Threads 4 -Seed 17
Add-Type -Path "$PSScriptRoot/Temporal.cs"
Add-Type -Path "$PSScriptRoot/Anatomy-Paired.cs"
Add-Type -Path "$PSScriptRoot/SourceGate.cs"
$null=[IO.Directory]::CreateDirectory($Destination)
if((Get-FileHash "$Closure/manifest.csv").Hash -cne (Get-Content "$Closure/manifest.sha256" -Raw).Trim()){throw 'Manifest changed'}
$cases=Import-Csv "$Closure/manifest.csv"
$original=$harmonic
foreach($case in $cases|Where-Object{$_.Split -eq 'Test' -and [int]$_.Id -in $Ids}) {
 $id=$case.Id;if(Test-Path "$Destination/$id-evaluation.csv"){throw 'Refusing overwrite'}
 $r=Import-Csv "$Closure/$id-capture.csv";$m=[int]$r.Ticks;$first=[int]$r.First;$count=[int]$r.Count;$end=$first+$count
 $d=Read-OfflineArray "$Closure/$id-D.bin" ([int]) ($case.VPhones.Length+2);$f=Read-OfflineArray "$Closure/$id-F0.bin" ([float]) $m;$st=Read-OfflineArray "$Closure/$id-Style.bin" ([float]) 128
 $u=Read-OfflineArray "$Closure/$id-Unvoiced.bin" ([float]) (512*$m);$v=Read-OfflineArray "$Closure/$id-Voiced.bin" ([float]) (512*$m);$n=Read-OfflineArray "$Closure/$id-Nasal.bin" ([float]) (512*$m)
 $sv=Read-OfflineArray "$Closure/$id-shared-voice.bin" ([float]) 5120;$uv=[TemporalNasal]::Move($u,$sv,$first,$count,7)
 $draw=New-OfflineDraws ($m*300) -VerifyRepeat
 $w=Read-OfflineWeight 'decoder.module.generator.m_source.l_linear.weight';$bias=Read-OfflineWeight 'decoder.module.generator.m_source.l_linear.bias'
 $liveSource=$original.Invoke($f,$draw.Uniform,$draw.Harmonic,$draw.Extra,$w,$bias,$null)
 $zero=[float[]]$f.Clone();[Array]::Clear($zero,$first,$count)
 $zeroSource=$original.Invoke($zero,$draw.Uniform,$draw.Harmonic,$draw.Extra,$w,$bias,$null)
 $offSource=[SourceGate]::Splice($liveSource,$zeroSource,$first*300,$count*300)
 $outside=[AnatomyProbe]::Prefix($liveSource,$offSource,$first*300);$suffix=[Linq.Enumerable]::SequenceEqual[float]([Linq.Enumerable]::Skip[float]($liveSource,$end*300),[Linq.Enumerable]::Skip[float]($offSource,$end*300));if($outside -ne $first*300 -or !$suffix){throw 'Nonlocal source change'}
 Write-OfflineArray "$Destination/$id-source-original.bin" $liveSource;Write-OfflineArray "$Destination/$id-source-gated.bin" $offSource
 $rec=[Collections.Generic.List[OfflineLevelRecord]]::new();$base=Invoke-OfflineGenerator $v $st $f $draw.Uniform $draw.Harmonic $draw.Extra -TokenDurations $d -LevelMode Live -LevelRecords $rec
 $states=[Collections.Generic.Dictionary[string,object]]::new([StringComparer]::Ordinal);foreach($x in $rec){$states.Add($x.Name,$x)};if($states.Count -ne 48){throw 'Missing states'}
 $lo=($first-4)*300;$hi=($end+4)*300;$start=$first*300;$stop=$end*300
 $active=@($f[$first..($end-1)]|Where-Object{$_ -gt 10});if(!$active.Count){throw 'No voiced source in test'};$lag=[int][Math]::Round(24000/($active|Measure-Object -Average).Average)
 $refBands=[AnatomyProbe]::Bands($base,$lo,$hi)
 $fields=[ordered]@{Oral=$u;Voiced=$v;Acquired=$uv;Nasal=$n};$pcms=@{};$rows=[Collections.Generic.List[object]]::new()
 foreach($gate in @('Original','Suppressed')){
   $selected=if($gate -eq 'Original'){,$liveSource}else{,$offSource}
   $proxy=[SourceGate]::new($selected);$harmonic=$proxy.GetType().GetMethod('Run').CreateDelegate([Func[float[],float[],float[],float[],float[],float[],float[],float[]]],$proxy)
   foreach($name in $fields.Keys){
    $pcm=Invoke-OfflineGenerator $fields[$name] $st $f $draw.Uniform $draw.Harmonic $draw.Extra -TokenDurations $d -LevelMode Supplied -SuppliedLevels $states
    if($gate -eq 'Original' -and $name -eq 'Voiced' -and ![Linq.Enumerable]::SequenceEqual[float]($base,$pcm)){throw 'Oracle source/level replay differs'}
    $key="$name-$gate";$pcms[$key]=$pcm;Write-OfflineWave "$Destination/$id-$key.wav" $pcm
    $bands=[AnatomyProbe]::Bands($pcm,$lo,$hi);$rows.Add([pscustomobject]@{Id=$id;Place=$case.Place;Field=$name;Excitation=$gate;VoicedTicks=$active.Count;ClosureTicks=$count;SpectralToVoiced=[AnatomyProbe]::Distance($bands,$refBands);SNRToVoiced=[AnatomyProbe]::SNR($base,$pcm,$lo,$hi);ClosureRms=[SourceGate]::Rms($pcm,$start,$stop);ClosurePeriodicity=[SourceGate]::Periodicity($pcm,$start,$stop,$lag);Lag=$lag;SourceOutsideExact=$true})
    Write-Host "Rendered $id $key"
   }
 }
 $harmonic=$original
 $rows|Export-Csv "$Destination/$id-evaluation.csv"
 $effects=foreach($gate in @('Original','Suppressed')){ $vb=[AnatomyProbe]::Bands($pcms["Voiced-$gate"],$lo,$hi);$ub=[AnatomyProbe]::Bands($pcms["Oral-$gate"],$lo,$hi);$ab=[AnatomyProbe]::Bands($pcms["Acquired-$gate"],$lo,$hi);[pscustomobject]@{Id=$id;Gate=$gate;OralToVoiced=[AnatomyProbe]::Distance($ub,$vb);AcquiredToVoiced=[AnatomyProbe]::Distance($ab,$vb);Gain=[AnatomyProbe]::Distance($ub,$vb)-[AnatomyProbe]::Distance($ab,$vb)}}
 $effects|Export-Csv "$Destination/$id-effects.csv"
}
