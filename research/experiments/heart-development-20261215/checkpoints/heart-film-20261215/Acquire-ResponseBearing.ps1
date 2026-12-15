#requires -Version 7.7
param([string]$Package='/mnt/data/phonics-direct',[string]$Runtime='/mnt/data/heart-runtime-20261215/portable',[string]$Prior='/mnt/data/heart-movement-20261215')
$ErrorActionPreference='Stop'
. "$Runtime/tools/Invoke-KokoroGeneratorOnly.ps1" -Mode Library -CompiledAssembly "$Runtime/Kokoro.OfflineRender.dll" -Threads 4 -Seed 17
. "$Package/Sum.ps1"
. "$Package/Operations.ps1"
. "$Package/HeartScore.ps1"
$respBank=Open-Operations "$Package/Operations.bin";$respScore=Open-HeartScore "$Package/HeartScore.bin"
$respPronounce=[Reflection.Assembly]::LoadFrom("$Runtime/Phonemizer.dll").GetType('CoreDriver',$true).GetMethod('Run').CreateDelegate([Func[string,object]])
Add-Type -TypeDefinition @'
using System;
public static class ResponseBearing {
 public static float[] Apply(float[] x,int m,int first,int count,float[][] basis,double[] a){float[] y=(float[])x.Clone();for(int c=0;c<512;c++)for(int t=first;t<first+count;t++){double d=0;for(int k=0;k<a.Length;k++)d+=a[k]*basis[k][2*c+t%2];y[c*m+t]+=(float)d;}return y;}
 public static double Dot(float[] a,float[] b,int start,int end){double s=0;for(int i=start;i<end;i++)s+=(double)a[i]*b[i];return s;}
 public static float[] Delta(float[] a,float[] b,double scale=1){float[] x=new float[a.Length];for(int i=0;i<x.Length;i++)x[i]=(float)((a[i]-b[i])*scale);return x;}
 public static double[] Fit(float[][] j,float[] desired,float[] prior,int prefix,int first,int last,double lambda){int n=j.Length;double[,] g=new double[n,n+1];double p=Math.Max(Dot(prior,prior,0,prefix),1e-18),l=Math.Max(Dot(desired,desired,first,last),1e-18);for(int i=0;i<n;i++){for(int k=0;k<n;k++)g[i,k]=Dot(j[i],j[k],first,last)/l+lambda*Dot(j[i],j[k],0,prefix)/p+(i==k?0.02:0);g[i,n]=Dot(j[i],desired,first,last)/l;}for(int i=0;i<n;i++){int pvt=i;for(int k=i+1;k<n;k++)if(Math.Abs(g[k,i])>Math.Abs(g[pvt,i]))pvt=k;for(int k=i;k<=n;k++)(g[i,k],g[pvt,k])=(g[pvt,k],g[i,k]);double v=g[i,i];for(int k=i;k<=n;k++)g[i,k]/=v;for(int k=0;k<n;k++)if(k!=i){v=g[k,i];for(int t=i;t<=n;t++)g[k,t]-=v*g[i,t];}}double[] a=new double[n];for(int i=0;i<n;i++)a[i]=Math.Clamp(g[i,n],-1.5,1.5);return a;}
 public static double[] Metrics(float[] y,float[] baseline,float[] desired,float[] prior,int prefix,int first,int last){float[] delta=Delta(y,baseline);float[] err=Delta(delta,desired);return new[]{Math.Sqrt(Dot(delta,delta,0,prefix)/Math.Max(1e-18,Dot(prior,prior,0,prefix))),Math.Sqrt(Dot(err,err,first,last)/Math.Max(1e-18,Dot(desired,desired,first,last))),Math.Sqrt(Dot(delta,delta,first,last)/Math.Max(1e-18,Dot(desired,desired,first,last)))};}
}
'@
# Source-derived phase split of the existing control, plus nasal contrast direction, normalized to equal basis norm.
$code=[IO.File]::ReadAllBytes("$Package/control.bin");$step=[BitConverter]::ToSingle($code,0);$basis=[float[][]]::new(4)
for($k=0;$k -lt 4;$k++){$basis[$k]=[float[]]::new(1024)}
for($c=0;$c -lt 512;$c++){foreach($ph in 0,1){$basis[$ph][2*$c+$ph]=$step*([int]$code[4+2*$c+$ph]-128);$basis[2+$ph][2*$c+$ph]=$respBank["P${ph}n"][$c]-$respBank["P${ph}m"][$c]}}
foreach($ph in 0,1){$a=[math]::Sqrt([ResponseBearing]::Dot($basis[$ph],$basis[$ph],0,1024));$b=[math]::Sqrt([ResponseBearing]::Dot($basis[2+$ph],$basis[2+$ph],0,1024));for($i=0;$i -lt 1024;$i++){$basis[2+$ph][$i]*=$a/$b}}
function Read-Wave([string]$p){$raw=[IO.File]::ReadAllBytes($p);$v=[float[]]::new(($raw.Length-44)/4);[Buffer]::BlockCopy($raw,44,$v,0,$raw.Length-44);return ,$v}
$respTexts=@('He flew the plane.','We heard the thin tin.','The train will stop.','The paint was wet.','She saw two planes.','The train is late.')
$weights=$null
foreach($id in 1,2,3,6){
 $phones=[string]$respPronounce.Invoke($respTexts[$id-1]).KokoroPhones;$score=Invoke-HeartScore $respScore $phones;$m=$score.F.Length;$seq='^'+$phones+'$';$token=$seq.LastIndexOf([char]'n');$first=0;for($i=0;$i -lt $token;$i++){$first+=2*$score.D[$i]};$count=2*$score.D[$token]
 $x=New-Field $respBank $phones $score 10;$style=(Read-OfflineVoiceRow af_heart $phones.Length).Acoustic;$draw=New-OfflineDraws ($m*300)
 $baseline=Invoke-OfflineGenerator $x $style ([float[]]$score.F) $draw.Uniform $draw.Harmonic $draw.Extra -TokenDurations $score.D -LevelMode Live
 $old=Read-Wave "$Prior/ending/$id-Baseline.wav";if(![Linq.Enumerable]::SequenceEqual[float]($baseline,$old)){throw 'Baseline differs from prior'}
 $desired=[ResponseBearing]::Delta((Read-Wave "$Prior/ending/$id-RepairFixed.wav"),$baseline);$priorDelta=[ResponseBearing]::Delta((Read-Wave "$Prior/ending/$id-RepairLive.wav"),$baseline)
 $prefix=($first-8)*300;$localFirst=$first*300;$localLast=[Math]::Min($baseline.Length,($first+$count+4)*300)
 function Render-Move([double[]]$w){$f=[ResponseBearing]::Apply($x,$m,$first,$count,$basis,$w);return ,(Invoke-OfflineGenerator $f $style ([float[]]$score.F) $draw.Uniform $draw.Harmonic $draw.Extra -TokenDurations $score.D -LevelMode Live)}
 if($id -eq 1){$jac=[float[][]]::new(4);for($k=0;$k -lt 4;$k++){$w=[double[]]::new(4);$w[$k]=0.25;$v=Render-Move $w;$jac[$k]=[ResponseBearing]::Delta($v,$baseline,4);Write-OfflineWave "$PSScriptRoot/pilot-direction-$k.wav" $v}
 # Predetermined equal relative penalty on earlier disturbance and target-local mismatch.
 $weights=[ResponseBearing]::Fit($jac,$desired,$priorDelta,$prefix,$localFirst,$localLast,1.0);$weights|Export-Clixml "$PSScriptRoot/response-weights.clixml";"Frozen weights $weights"
 }
 $scaled=[double[]]@(0.5,0.5,0,0);$orig=[double[]]@(1,1,0,0);$arms=[ordered]@{Original=$orig;Half=$scaled;ResponseBearing=$weights}
 foreach($arm in $arms.Keys){$v=if($arm -eq 'Original'){Read-Wave "$Prior/ending/$id-RepairLive.wav"}else{Render-Move $arms[$arm]};$r=[ResponseBearing]::Metrics($v,$baseline,$desired,$priorDelta,$prefix,$localFirst,$localLast);Write-OfflineWave "$PSScriptRoot/response-$id-$arm.wav" $v;[pscustomobject]@{Id=$id;Text=$respTexts[$id-1];Arm=$arm;PrefixRatio=$r[0];LocalTargetError=$r[1];LocalMovementRatio=$r[2];Start=$first;Count=$count;Weights=($arms[$arm] -join ';')}|Export-Csv "$PSScriptRoot/response.csv" -Append;"$id $arm $($r -join ' ')"}
}
