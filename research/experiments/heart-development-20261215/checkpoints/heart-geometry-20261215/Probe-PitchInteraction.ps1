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
$destination=Join-Path $PSScriptRoot 'pitch-factorial';$null=[IO.Directory]::CreateDirectory($destination)
$rows=[Collections.Generic.List[object]]::new();$id=0
foreach($sentence in @('The thick cloth was soft.','The north wind blew.')){
 $id++;$answer=$pronounce.Invoke($sentence);$phones=[string]$answer.KokoroPhones;if(!$answer.Complete){throw 'Incomplete'}
 $score=Invoke-HeartScore $scoreBank $phones;$m=$score.F.Length;$x=New-Field $baselineBank $phones $score 10
 $acousticStyle=(Read-OfflineVoiceRow af_heart $phones.Length).Acoustic;$draw=New-OfflineDraws ($m*300)
 $segments=[Collections.Generic.List[object]]::new();$pos=0;$seq='^'+$phones+'$'
 for($token=0;$token -lt $seq.Length;$token++){$n=2*$score.D[$token];if($seq[$token] -ceq 'θ' -or $seq[$token] -ceq 'ð'){$segments.Add([pscustomobject]@{Phone=[string]$seq[$token];Token=$token;Start=$pos;End=$pos+$n})};$pos+=$n}
 if(!$segments.Count){throw 'No probe phoneme'}
 foreach($pitchArm in 'Original','Unvoiced'){
 $pitch=[float[]]$score.F.Clone();if($pitchArm -eq 'Unvoiced'){foreach($seg in $segments){for($t=$seg.Start;$t -lt $seg.End;$t++){$pitch[$t]=0}}}
 foreach($arm in 'Baseline','Plus','Minus'){
  $field=[float[]]$x.Clone();$sign=if($arm.EndsWith('Plus')){0.5}elseif($arm.EndsWith('Minus')){-0.5}else{0.0};$basis=if($arm.StartsWith('Shuffled')){$shuffle}else{$direction}
  if($sign -ne 0){foreach($seg in $segments){for($t=$seg.Start;$t -lt $seg.End;$t++){for($c=0;$c -lt 512;$c++){$field[$c*$m+$t]+=[float]($sign*$basis[$t%2][$c])}}}}
  $pcm=Invoke-OfflineGenerator $field $acousticStyle $pitch $draw.Uniform $draw.Harmonic $draw.Extra
  $wav="$destination/$id-$pitchArm-$arm.wav";Write-OfflineWave $wav $pcm
  foreach($seg in $segments){$a=[FricationMetric]::Measure($pcm,$seg.Start*300,$seg.End*300);$rows.Add([pscustomobject]@{Case=$id;Text=$sentence;Phones=$phones;Phone=$seg.Phone;Token=$seg.Token;Start=$seg.Start;End=$seg.End;PitchArm=$pitchArm;Arm=$arm;HighBandDb=$a[0];CentroidHz=$a[1];Rms=$a[2];Windows=$a[3];WaveHash=(Get-FileHash $wav).Hash})}
 }
 }
 $rows|Export-Csv "$PSScriptRoot/pitch-factorial.csv"
}
$rows|Format-Table Case,Phone,Token,PitchArm,Arm,HighBandDb,CentroidHz,Rms
