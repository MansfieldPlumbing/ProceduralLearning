#requires -Version 7.7
param([string]$Package='/mnt/data/phonics-direct',[string]$Runtime='/mnt/data/heart-runtime-20261215/portable')
$ErrorActionPreference='Stop'
. "$Runtime/tools/Invoke-KokoroGeneratorOnly.ps1" -Mode Library -CompiledAssembly "$Runtime/Kokoro.OfflineRender.dll" -Threads 4 -Seed 17
. "$Package/Sum.ps1"
. "$Package/Operations.ps1"
. "$Package/HeartScore.ps1"
$pronounce=[Reflection.Assembly]::LoadFrom("$Runtime/Phonemizer.dll").GetType('CoreDriver',$true).GetMethod('Run').CreateDelegate([Func[string,object]])
$source=Open-Operations "$PSScriptRoot/ExactPair.bin" # only lessons 1-32
$baselineBank=Open-Operations "$Package/Operations.bin"
$scoreBank=Open-HeartScore "$Package/HeartScore.bin"
# Authored contrast nomination, no target /theta/ or /eth/ used in direction derivation.
$direction=[float[][]]::new(2)
for($phase=0;$phase -lt 2;$phase++){
 $v=[float[]]::new(512);$s=$source["P${phase}s"];$f=$source["P${phase}f"];$z=$source["P${phase}z"];$w=$source["P${phase}v"]
 if(!$s -or !$f -or !$z -or !$w){throw 'Missing acquisition contrast'}
 for($c=0;$c -lt 512;$c++){$v[$c]=(($s[$c]-$f[$c])+($z[$c]-$w[$c]))*0.5};$direction[$phase]=$v
}
$permutation=[int[]](0..511);[Random]::new(20261215).Shuffle($permutation)
$shuffle=[float[][]]::new(2);for($phase=0;$phase -lt 2;$phase++){$shuffle[$phase]=[float[]]::new(512);for($c=0;$c -lt 512;$c++){$shuffle[$phase][$c]=$direction[$phase][$permutation[$c]]}}
Add-Type -TypeDefinition @'
using System;
public static class FricationMetric {
 public static double[] Measure(float[] x,int start,int end){
  // 512-point Hann periodograms, centers spaced 128 samples. For short phone use zero-padding, but no neighboring samples.
  const int N=512;double high=0,total=0,weighted=0,energy=0;int count=0;
  start=Math.Max(0,start);end=Math.Min(end,x.Length);if(end<=start)throw new ArgumentException("extent");
  for(int i=start;i<end;i++)energy+=(double)x[i]*x[i];
  for(int center=start+(Math.Min(N,end-start)/2);center<end;center+=128){
   double[] re=new double[N],im=new double[N];for(int i=0;i<N;i++){int k=center-N/2+i;if(k>=start&&k<end)re[i]=x[k]*(.5-.5*Math.Cos(2*Math.PI*i/(N-1)));}
   for(int i=1,j=0;i<N;i++){int bit=N>>1;for(; (j&bit)!=0;bit>>=1)j^=bit;j^=bit;if(i<j){(re[i],re[j])=(re[j],re[i]);}}
   for(int len=2;len<=N;len*=2){double a=-2*Math.PI/len;for(int i=0;i<N;i+=len){for(int j=0;j<len/2;j++){double c=Math.Cos(a*j),s=Math.Sin(a*j);int k=i+j,l=k+len/2;double u=re[l]*c-im[l]*s,v=re[l]*s+im[l]*c;re[l]=re[k]-u;im[l]=im[k]-v;re[k]+=u;im[k]+=v;}}}
   for(int k=1;k<=N/2;k++){double hz=k*24000.0/N,p=re[k]*re[k]+im[k]*im[k];total+=p;weighted+=hz*p;if(hz>=4000&&hz<=10000)high+=p;}count++;
  }
  return new[]{10*Math.Log10(Math.Max(1e-20,high)/Math.Max(1e-20,total)),weighted/Math.Max(1e-20,total),Math.Sqrt(energy/(end-start)),(double)count};
 }
}
'@
# Test whether target-local contextual coefficients or generator context outside the interval carry the sign.
# Donor is the known opposing response, not an independent validation specimen.
$dest=Join-Path $PSScriptRoot 'normalization-bearing';$null=[IO.Directory]::CreateDirectory($dest)
$specs=[Collections.Generic.List[object]]::new()
foreach($sentence in @('The thick cloth was soft.','The north wind blew.')){
 $ans=$pronounce.Invoke($sentence);$phones=[string]$ans.KokoroPhones;if(!$ans.Complete){throw 'Incomplete'}
 $score=Invoke-HeartScore $scoreBank $phones;$keys=Get-Bearings $phones $score;$m=$keys.Count;$x=New-Field $baselineBank $phones $score 10
 $seq='^'+$phones+'$';$pos=0;$seg=$null
 for($i=0;$i -lt $seq.Length;$i++){$n=2*$score.D[$i];if($seq[$i] -ceq 'θ'){$seg=[pscustomobject]@{Token=$i;Start=$pos;End=$pos+$n;Length=$n}};$pos+=$n};if(!$seg){throw 'Missing theta'}
 $specs.Add([pscustomobject]@{Text=$sentence;Phones=$phones;Score=$score;Keys=$keys;M=$m;X=$x;Seg=$seg})
}
# The instrument supplies the oracle; nominate stage and branch bearings from site names,
# then acquire a site-subset based on the signed response of one target only.
$states=[Collections.Generic.List[object]]::new()
foreach($i in 0,1){$a=$specs[$i];$levels=[Collections.Generic.Dictionary[string,object]]::new([StringComparer]::Ordinal)
 foreach($r in (Import-Clixml "$PSScriptRoot/normalization-swap-confirm/$($i+1)-moments.clixml")){$levels.Add([string]$r.Name,[pscustomobject]@{Channels=[int]$r.Channels;Statistics=[double[]]$r.Statistics})}
 $states.Add([pscustomobject]@{Style=(Read-OfflineVoiceRow af_heart $a.Phones.Length).Acoustic;Draw=(New-OfflineDraws ($a.M*300));Levels=$levels})
}
$names=[string[]]@($states[0].Levels.Keys|Sort-Object)
$rows=[Collections.Generic.List[object]]::new()
function Measure-Bearing([int]$case,[string]$label,[string[]]$siteNames){
 $a=$specs[$case];$st=$states[$case];$m=$a.M;$s=$a.Seg;$sup=[Collections.Generic.Dictionary[string,object]]::new([StringComparer]::Ordinal)
 foreach($name in $names){$sup.Add($name,$(if($siteNames -ccontains $name){$states[1-$case].Levels[$name]}else{$st.Levels[$name]}))}
 $outcomes=[Collections.Generic.List[double]]::new()
 foreach($sign in -0.5,0.5){$field=[float[]]$a.X.Clone();for($t=$s.Start;$t -lt $s.End;$t++){for($c=0;$c -lt 512;$c++){$field[$c*$m+$t]+=[float]($sign*$direction[$t%2][$c])}}
  $pcm=Invoke-OfflineGenerator $field $st.Style ([float[]]$a.Score.F) $st.Draw.Uniform $st.Draw.Harmonic $st.Draw.Extra -TokenDurations $a.Score.D -LevelMode Supplied -SuppliedLevels $sup
  $wav="$dest/$case-$label-$sign.wav";Write-OfflineWave $wav $pcm;$v=[FricationMetric]::Measure($pcm,$s.Start*300,$s.End*300);$outcomes.Add($v[0]);
  $rows.Add([pscustomobject]@{Case=$case;Text=$a.Text;Bearing=$label;Sites=$siteNames.Count;Names=$siteNames -join ';';Sign=$sign;HighBandDb=$v[0];CentroidHz=$v[1];Rms=$v[2];WaveHash=(Get-FileHash $wav).Hash})
 }
 $rows|Export-Csv "$PSScriptRoot/normalization-bearing.csv"; $delta=$outcomes[1]-$outcomes[0];Write-Host "$case $label $($siteNames.Count): $delta";return $delta
}
$groups=[ordered]@{Noise0='^generator\.noise_res\.0\.';Branches0='^generator\.resblocks\.[012]\.';Noise1='^generator\.noise_res\.1\.';Branches1='^generator\.resblocks\.[345]\.'}
$candidates=[Collections.Generic.List[object]]::new()
foreach($g in $groups.Keys){$subset=[string[]]@($names|Where-Object {$_ -cmatch $groups[$g]});$delta=Measure-Bearing 0 $g $subset;$candidates.Add([pscustomobject]@{Name=$g;Names=$subset;Sites=$subset.Count;Delta=$delta})}
$best=$candidates|Where-Object Delta -gt 0|Sort-Object Sites,@{Expression='Delta';Descending=$true}|Select-Object -First 1
if(!$best){'No single family reverses sign';return}
if($best.Sites -gt 6){foreach($prefix in @($best.Names|ForEach-Object {$_ -replace '\.adain[12]\.\d+$',''}|Sort-Object -Unique)){$subset=[string[]]@($names|Where-Object {$_.StartsWith($prefix+'.',[StringComparison]::Ordinal)});$label=$prefix.Replace('.','_');$delta=Measure-Bearing 0 $label $subset;$candidates.Add([pscustomobject]@{Name=$label;Names=$subset;Sites=$subset.Count;Delta=$delta})}}
$best=$candidates|Where-Object Delta -gt 0|Sort-Object Sites,@{Expression='Delta';Descending=$true}|Select-Object -First 1
$best|Export-Clixml "$PSScriptRoot/normalization-bearing-selected.clixml"; $candidates|Export-Clixml "$PSScriptRoot/normalization-bearing-candidates.clixml"
$reverse=Measure-Bearing 1 ('Selected-'+$best.Name) $best.Names
$unused=[string[]]@($names|Where-Object {$_ -cnotin $best.Names});[Random]::new(20261215).Shuffle($unused);$random=[string[]]$unused[0..($best.Sites-1)]
$null=Measure-Bearing 0 'RandomEqualCount' $random;$null=Measure-Bearing 1 'RandomEqualCount' $random
[pscustomobject]@{Selected=$best.Name;Sites=$best.Sites;TrainingDelta=$best.Delta;ReverseDelta=$reverse;ReverseSignTransferred=($reverse -lt 0);Scope='Two previously exposed opposing contexts; not independent audio evaluation'}|Export-Clixml "$PSScriptRoot/normalization-bearing-receipt.clixml"
