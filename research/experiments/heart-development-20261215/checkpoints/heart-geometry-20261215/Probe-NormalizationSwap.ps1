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
$dest=Join-Path $PSScriptRoot 'normalization-swap';$null=[IO.Directory]::CreateDirectory($dest)
$specs=[Collections.Generic.List[object]]::new()
foreach($sentence in @('The thick cloth was soft.','The north wind blew.')){
 $ans=$pronounce.Invoke($sentence);$phones=[string]$ans.KokoroPhones;if(!$ans.Complete){throw 'Incomplete'}
 $score=Invoke-HeartScore $scoreBank $phones;$keys=Get-Bearings $phones $score;$m=$keys.Count;$x=New-Field $baselineBank $phones $score 10
 $seq='^'+$phones+'$';$pos=0;$seg=$null
 for($i=0;$i -lt $seq.Length;$i++){$n=2*$score.D[$i];if($seq[$i] -ceq 'θ'){$seg=[pscustomobject]@{Token=$i;Start=$pos;End=$pos+$n;Length=$n}};$pos+=$n};if(!$seg){throw 'Missing theta'}
 $specs.Add([pscustomobject]@{Text=$sentence;Phones=$phones;Score=$score;Keys=$keys;M=$m;X=$x;Seg=$seg})
}
$rows=[Collections.Generic.List[object]]::new()
for($i=0;$i -lt 2;$i++){
 $a=$specs[$i];$b=$specs[1-$i];$m=$a.M;$n=$b.M;$s=$a.Seg;$d=$b.Seg
 $style=(Read-OfflineVoiceRow af_heart $a.Phones.Length).Acoustic;$draw=New-OfflineDraws ($m*300)
 foreach($arm in 'Original','ContextViews','LocalField','LocalFieldAndHalo'){
  $base=[float[]]$a.X.Clone()
  if($arm -ne 'Original'){
   for($j=0;$j -lt $s.Length;$j++){
    $t=$s.Start+$j;$q=$d.Start+2*[int][math]::Floor((($j -shr 1)+0.5)*($d.Length/2)/($s.Length/2))+($j%2)
    if($q -ge $d.End){throw 'mapping'}
    if($arm -eq 'ContextViews'){
     foreach($k in 2,3,6,7,8,9){$old=$baselineBank[$a.Keys[$t][$k]];$new=$baselineBank[$b.Keys[$q][$k]];for($c=0;$c -lt 512;$c++){if($old){$base[$c*$m+$t]-=$old[$c]};if($new){$base[$c*$m+$t]+=$new[$c]}}}
    }else{for($c=0;$c -lt 512;$c++){$base[$c*$m+$t]=$b.X[$c*$n+$q]}}
   }
   if($arm -eq 'LocalFieldAndHalo'){
    # Four 80-Hz ticks on each side, relative to entry/release; no timing or F0 swap.
    foreach($j in -4..-1){$t=$s.Start+$j;$q=$d.Start+$j;for($c=0;$c -lt 512;$c++){$base[$c*$m+$t]=$b.X[$c*$n+$q]}}
    foreach($j in 0..3){$t=$s.End+$j;$q=$d.End+$j;for($c=0;$c -lt 512;$c++){$base[$c*$m+$t]=$b.X[$c*$n+$q]}}
   }
  }
  foreach($sign in -0.5,0.5){
   $field=[float[]]$base.Clone();for($t=$s.Start;$t -lt $s.End;$t++){for($c=0;$c -lt 512;$c++){$field[$c*$m+$t]+=[float]($sign*$direction[$t%2][$c])}}
   $pcm=Invoke-OfflineGenerator $field $style ([float[]]$a.Score.F) $draw.Uniform $draw.Harmonic $draw.Extra
   $wav="$dest/$i-$arm-$sign.wav";Write-OfflineWave $wav $pcm;$v=[FricationMetric]::Measure($pcm,$s.Start*300,$s.End*300)
   $rows.Add([pscustomobject]@{Case=$i;Text=$a.Text;Donor=$b.Text;Arm=$arm;Sign=$sign;Start=$s.Start;End=$s.End;HighBandDb=$v[0];CentroidHz=$v[1];Rms=$v[2];WaveHash=(Get-FileHash $wav).Hash})
  }
 }
 $rows|Export-Csv "$PSScriptRoot/context-swap.csv";"Case $i complete"
}
# Acquire baseline global moments in each context, freeze them, then exchange them.
$states=[Collections.Generic.List[object]]::new()
foreach($a in $specs){
 $style=(Read-OfflineVoiceRow af_heart $a.Phones.Length).Acoustic;$draw=New-OfflineDraws ($a.M*300)
 $records=[Collections.Generic.List[OfflineLevelRecord]]::new()
 $pcm=Invoke-OfflineGenerator $a.X $style ([float[]]$a.Score.F) $draw.Uniform $draw.Harmonic $draw.Extra -TokenDurations $a.Score.D -LevelMode Live -LevelRecords $records
 $levels=[Collections.Generic.Dictionary[string,object]]::new([StringComparer]::Ordinal)
 foreach($r in $records){$levels.Add($r.Name,$r)}
 if($levels.Count -ne 48){throw "Wrong site count $($levels.Count)"}
 $replay=Invoke-OfflineGenerator $a.X $style ([float[]]$a.Score.F) $draw.Uniform $draw.Harmonic $draw.Extra -TokenDurations $a.Score.D -LevelMode Supplied -SuppliedLevels $levels
 $err=0.;$signal=0.;for($j=0;$j -lt $pcm.Length;$j++){$diff=[double]$pcm[$j]-$replay[$j];$err+=$diff*$diff;$signal+=[double]$pcm[$j]*$pcm[$j]}
 "Self replay sites $($levels.Count), SNR $([math]::Round(10*[math]::Log10($signal/[math]::Max(1e-30,$err)),2))"
 $states.Add([pscustomobject]@{Style=$style;Draw=$draw;Levels=$levels})
 $records|Export-Clixml "$dest/$($states.Count)-moments.clixml"
}
$rows=[Collections.Generic.List[object]]::new()
for($i=0;$i -lt 2;$i++){
 $a=$specs[$i];$b=$specs[1-$i];$m=$a.M;$n=$b.M;$s=$a.Seg;$d=$b.Seg;$st=$states[$i]
 foreach($fieldArm in 'Original','DonorLocalAndHalo'){
  $base=[float[]]$a.X.Clone()
  if($fieldArm -ne 'Original'){
   for($j=0;$j -lt $s.Length;$j++){$t=$s.Start+$j;$q=$d.Start+2*[int][math]::Floor((($j -shr 1)+0.5)*($d.Length/2)/($s.Length/2))+($j%2);for($c=0;$c -lt 512;$c++){$base[$c*$m+$t]=$b.X[$c*$n+$q]}}
   foreach($j in -4..-1){$t=$s.Start+$j;$q=$d.Start+$j;for($c=0;$c -lt 512;$c++){$base[$c*$m+$t]=$b.X[$c*$n+$q]}}
   foreach($j in 0..3){$t=$s.End+$j;$q=$d.End+$j;for($c=0;$c -lt 512;$c++){$base[$c*$m+$t]=$b.X[$c*$n+$q]}}
  }
  foreach($moments in 'Self','Donor'){
   $supplied=if($moments -eq 'Self'){$st.Levels}else{$states[1-$i].Levels}
   foreach($sign in -0.5,0.5){
    $field=[float[]]$base.Clone();for($t=$s.Start;$t -lt $s.End;$t++){for($c=0;$c -lt 512;$c++){$field[$c*$m+$t]+=[float]($sign*$direction[$t%2][$c])}}
    $pcm=Invoke-OfflineGenerator $field $st.Style ([float[]]$a.Score.F) $st.Draw.Uniform $st.Draw.Harmonic $st.Draw.Extra -TokenDurations $a.Score.D -LevelMode Supplied -SuppliedLevels $supplied
    $wav="$dest/$i-$fieldArm-$moments-$sign.wav";Write-OfflineWave $wav $pcm;$v=[FricationMetric]::Measure($pcm,$s.Start*300,$s.End*300)
    $rows.Add([pscustomobject]@{Case=$i;Text=$a.Text;Field=$fieldArm;Moments=$moments;Sign=$sign;Start=$s.Start;End=$s.End;HighBandDb=$v[0];CentroidHz=$v[1];Rms=$v[2];WaveHash=(Get-FileHash $wav).Hash})
   }
  }
 }
 $rows|Export-Csv "$PSScriptRoot/normalization-swap.csv";"Case $i complete"
}
