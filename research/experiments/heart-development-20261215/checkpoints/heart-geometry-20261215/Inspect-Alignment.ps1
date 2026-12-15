$ErrorActionPreference="Stop"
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
function Read-WaveFloat([string]$path){$bytes=[IO.File]::ReadAllBytes($path);if([Text.Encoding]::ASCII.GetString($bytes,36,4) -cne 'data'){throw 'unexpected wav'};$len=[BitConverter]::ToInt32($bytes,40);$x=[float[]]::new($len/4);[Buffer]::BlockCopy($bytes,44,$x,0,$len);return ,$x}
$rows=foreach($g in (Import-Csv "$PSScriptRoot/context-swap.csv"|Group-Object Case,Arm)){
 $p=$g.Group|Where-Object Sign -eq '0.5';$n=$g.Group|Where-Object Sign -eq '-0.5';$xp=Read-WaveFloat "$PSScriptRoot/context-swap/$($p.Case)-$($p.Arm)-0.5.wav";$xn=Read-WaveFloat "$PSScriptRoot/context-swap/$($n.Case)-$($n.Arm)--0.5.wav"
 foreach($shift in -8..8){$first=([int]$p.Start+$shift)*300;$end=([int]$p.End+$shift)*300;if($first -lt 0 -or $end -gt $xp.Length){continue};$a=[FricationMetric]::Measure($xp,$first,$end);$b=[FricationMetric]::Measure($xn,$first,$end);$de=0.0;$e=0.0;for($j=$first;$j -lt $end;$j++){$v=$xp[$j]-$xn[$j];$de+=$v*$v;$e+=($xp[$j]*$xp[$j]+$xn[$j]*$xn[$j])/2};[pscustomobject]@{Case=$p.Case;Arm=$p.Arm;Shift=$shift;HighDelta=$a[0]-$b[0];CentroidDelta=$a[1]-$b[1];DifferenceDb=10*[math]::Log10([math]::Max(1e-20,$de)/[math]::Max(1e-20,$e))}}
}
$rows|Export-Csv "$PSScriptRoot/alignment-sweep.csv"
$rows|Where-Object Arm -eq 'Original'|Format-Table Case,Shift,HighDelta,CentroidDelta,DifferenceDb
