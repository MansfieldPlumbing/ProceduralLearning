#requires -Version 7.7
param([string]$Package='/mnt/data/phonics-direct',[string]$Runtime='/mnt/data/heart-runtime-20261215/portable')
$ErrorActionPreference='Stop'
. "$Runtime/tools/Invoke-KokoroGeneratorOnly.ps1" -Mode Library -CompiledAssembly "$Runtime/Kokoro.OfflineRender.dll" -Threads 4 -Seed 17
. "$Package/Sum.ps1"
. "$Package/Operations.ps1"
$filmBank=Open-Operations "$Package/Operations.bin"
Add-Type -TypeDefinition @'
using System;
public static class FilmProbe {
 public static float[] Coeff(int c,float[] style,float[] fc,float[] bias,float[] nw,float[] nb,double[] stats){float[] r=new float[2*c];for(int i=0;i<c;i++){float g=0,b=0;for(int j=0;j<style.Length;j++){g+=fc[i*style.Length+j]*style[j];b+=fc[(i+c)*style.Length+j]*style[j];}g=1+(g+bias[i]);b+=bias[i+c];float inv=1/MathF.Sqrt((float)stats[c+i]+1e-5f);r[i]=inv*nw[i]*g;r[c+i]=(nb[i]-(float)stats[i]*inv*nw[i])*g+b;}return r;}
 public static float[] Apply(float[] x,int c,int f,float[] ab){if(x.Length!=c*f||ab.Length!=2*c)throw new ArgumentException("shape");float[] y=new float[x.Length];for(int i=0;i<c;i++)for(int t=0;t<f;t++)y[i*f+t]=x[i*f+t]*ab[i]+ab[i+c];return y;}
 public static double[] Compare(float[] a,float[] b,int count){double s=0,e=0,max=0;int eq=0;for(int i=0;i<count;i++){double d=(double)a[i]-b[i];s+=(double)a[i]*a[i];e+=d*d;max=Math.Max(max,Math.Abs(d));if(BitConverter.SingleToInt32Bits(a[i])==BitConverter.SingleToInt32Bits(b[i]))eq++;}return new[]{10*Math.Log10(Math.Max(s,1e-30)/Math.Max(e,1e-30)),max,eq};}
 public static float[] Prefix(float[] x,int c,int frames,int n){float[] y=new float[c*n];for(int i=0;i<c;i++)Array.Copy(x,i*frames,y,i*n,n);return y;}
}
'@
$original=(Get-Command Invoke-OfflineAdaIn).ScriptBlock.ToString()
$needle='    $watch = [Diagnostics.Stopwatch]::StartNew()'
if(!$original.Contains($needle)){throw 'Source anchor changed'}
$inject=@'
    if($null -ne $script:FilmActive -and $Name.StartsWith('generator.',[StringComparison]::Ordinal)) {
        if(!$script:FilmActive.ContainsKey($Name)){throw "Missing affine site $Name"}
        $script:FilmCalls++
        return ,([FilmProbe]::Apply($InputValues,$Channels,$Frames,$script:FilmActive[$Name]))
    }
'@
Set-Item Function:Invoke-OfflineAdaIn ([scriptblock]::Create($original.Replace($needle,$inject+"`n"+$needle)))
$script:FilmActive=$null;$script:FilmCalls=0
function Get-Spec([int]$id,[string]$kind){
 $stem="$Package/classroom/$id-Fused";$j=Get-Content "$stem.json" -Raw|ConvertFrom-Json
 $d=[int[]]$j.Durations;$f=[float[]]$j.F0;$n=[float[]]$j.N;$m=$f.Length;$style=(Read-OfflineVoiceRow af_heart $j.Phones.Length).Acoustic
 if($style.Length -ne 128){$style=(Read-OfflineVoiceRow af_heart $j.Phones.Length).Acoustic}
 $x=if($kind -eq 'Fused'){Read-OfflineArray "$stem.bin" ([float]) (512*$m)}else{New-Field $filmBank $j.Phones @{D=$d;F=$f;N=$n} 10}
 [pscustomobject]@{Id=$id;Kind=$kind;X=[float[]]$x;D=$d;F=$f;Style=$style;M=$m;Draw=(New-OfflineDraws ($m*300))}
}
function Get-Live($a){
 $script:FilmActive=$null;$records=[Collections.Generic.List[OfflineLevelRecord]]::new();$pcm=Invoke-OfflineGenerator $a.X $a.Style $a.F $a.Draw.Uniform $a.Draw.Harmonic $a.Draw.Extra -TokenDurations $a.D -LevelMode Live -LevelRecords $records
 $film=[Collections.Generic.Dictionary[string,float[]]]::new([StringComparer]::Ordinal)
 foreach($r in $records){$s=$adaInCache['decoder.module.'+$r.Name];if(!$s){throw "Cache missing $($r.Name)"};$film.Add($r.Name,[FilmProbe]::Coeff($r.Channels,$a.Style,$s.Fc,$s.Bias,$s.NormWeight,$s.NormBias,$r.Statistics))}
 if($film.Count -ne 48){throw 'site extent'}
 [pscustomobject]@{PCM=$pcm;Film=$film}
}
function Get-Render($a,$film){$script:FilmActive=$film;$script:FilmCalls=0;try{$pcm=Invoke-OfflineGenerator $a.X $a.Style $a.F $a.Draw.Uniform $a.Draw.Harmonic $a.Draw.Extra;if($script:FilmCalls -ne 48){throw "Film count $script:FilmCalls"};return ,$pcm}finally{$script:FilmActive=$null}}
function New-Average($list){$out=[Collections.Generic.Dictionary[string,float[]]]::new([StringComparer]::Ordinal);foreach($k in $list[0].Keys){$v=[float[]]::new($list[0][$k].Length);foreach($f in $list){for($i=0;$i -lt $v.Length;$i++){$v[$i]+=$f[$k][$i]/$list.Count}};$out.Add($k,$v)};return ,$out}
function New-Arm($a,$template,[string]$kind){$out=[Collections.Generic.Dictionary[string,float[]]]::new([StringComparer]::Ordinal);foreach($k in $template.Keys){$c=[int]($template[$k].Length/2);$s=$adaInCache['decoder.module.'+$k];$v=[float[]]::new(2*$c);if($kind -eq 'Identity'){for($i=0;$i -lt $c;$i++){$v[$i]=1}}else{$stats=[double[]]::new(2*$c);for($i=0;$i -lt $c;$i++){$stats[$i+$c]=1-1e-5};$v=[FilmProbe]::Coeff($c,$a.Style,$s.Fc,$s.Bias,$s.NormWeight,$s.NormBias,$stats)};$out.Add($k,$v)};return ,$out}
$cal=[Collections.Generic.List[object]]::new();foreach($id in 1,2,3,4){$a=Get-Spec $id Procedural;$live=Get-Live $a;$cal.Add($live.Film);"Cal $id $($a.M)"}
$fixed=New-Average $cal;$fixed|Export-Clixml "$PSScriptRoot/fixed-film.clixml"
foreach($id in 41,42){foreach($kind in 'Procedural','Fused'){
 $a=Get-Spec $id $kind;$live=Get-Live $a
 $arms=[ordered]@{Oracle=$live.Film;Fixed=$fixed;StyleOnly=(New-Arm $a $fixed Style);Identity=(New-Arm $a $fixed Identity)}
 Write-OfflineWave "$PSScriptRoot/$id-$kind-Live.wav" $live.PCM
 foreach($name in $arms.Keys){$watch=[Diagnostics.Stopwatch]::StartNew();$pcm=Get-Render $a $arms[$name];$watch.Stop();$r=[FilmProbe]::Compare($live.PCM,$pcm,$pcm.Length);Write-OfflineWave "$PSScriptRoot/$id-$kind-$name.wav" $pcm;[pscustomobject]@{Id=$id;Field=$kind;Arm=$name;SNR=$r[0];MaxError=$r[1];ExactSamples=$r[2];Samples=$pcm.Length;Ms=$watch.Elapsed.TotalMilliseconds;AffineCalls=48}|Export-Csv "$PSScriptRoot/film.csv" -Append;"$id $kind $name SNR $($r[0])"}
 if($kind -eq 'Procedural'){$n=0;$d=[Collections.Generic.List[int]]::new();foreach($v in $a.D){if(($n+2*$v) -gt ($a.M*0.7)){break};$d.Add($v);$n+=2*$v};$short=[pscustomobject]@{X=[FilmProbe]::Prefix($a.X,512,$a.M,$n);Style=$a.Style;F=[float[]]$a.F[0..($n-1)];D=$d.ToArray();Draw=[pscustomobject]@{Uniform=$a.Draw.Uniform;Harmonic=[float[]]$a.Draw.Harmonic[0..(9*300*$n-1)];Extra=[float[]]$a.Draw.Extra[0..(300*$n-1)]}}
 $shortLive=Get-Live $short;$fullFixed=Get-Render $a $fixed;$shortFixed=Get-Render $short $fixed
 foreach($guard in 4,8,16,24){$count=($n-$guard)*300;if($count -le 0){continue};foreach($name in 'Live','Fixed'){$pair=if($name -eq 'Live'){@($live.PCM,$shortLive.PCM)}else{@($fullFixed,$shortFixed)};$r=[FilmProbe]::Compare($pair[0],$pair[1],$count);[pscustomobject]@{Id=$id;Arm=$name;CutTicks=$n;GuardTicks=$guard;Samples=$count;Exact=$r[2];SNR=$r[0];MaxError=$r[1]}|Export-Csv "$PSScriptRoot/prefix.csv" -Append}}
 }
}}
