#requires -Version 7.7
param([string]$Root=(Join-Path $PSScriptRoot '../Student'),[Parameter(Mandatory)][string]$ModelPath)
$ErrorActionPreference='Stop'
if(!(Test-Path -LiteralPath $ModelPath -PathType Leaf)){throw 'Provide existing model file to exercise the automatic-load boundary'}
# Same driver already resident in a consumer runspace; no second load context or tokenization.
$driverPath=Join-Path $Root 'lib/Dev.MansfieldPlumbing.English.Driver.5DF96F16D24C38A0.dll'
$driver=[Reflection.Assembly]::LoadFrom($driverPath)
. (Join-Path $Root 'Invoke-Student.ps1') -Operation Library -LinguisticOnly -ModelPath $ModelPath
if(![object]::ReferenceEquals([CoreEngine].Assembly,$driver)){throw 'Driver identity changed'}
if($null -ne ('checkpoint'|ForEach-Object{Get-Variable $_ -ErrorAction SilentlyContinue})){throw 'Reference checkpoint initialized in linguistic consumer mode'}
$sw=[Diagnostics.Stopwatch]::StartNew();$c=Get-StudentComposition 'She might not buy the book. The cat waited.';$cold=$sw.Elapsed.TotalMilliseconds
$r=[CoreDriver]::Run($c.Text)
if(!$r.Complete -or ![Linq.Enumerable]::SequenceEqual[int]($r.SymbolIds,$c.Pronunciation.SymbolIds)){throw 'Product driver symbol parity failed'}
$a=New-StudentLinguisticAttention $c
try{
    $focus=$c.FiniteClauses[0].Negation;$edges=$a.Attend($focus)
    $binding=@($c.TokenBindings|Where-Object {[object]::ReferenceEquals($_.Operand,$focus)})[0]
    if(!$binding.HasEmission -or $edges.Count -eq 0){throw 'Focus-to-phone coordinate not available'}
    "PASS same already-loaded driver; symbol parity; no reference checkpoint; source focus=$($focus.Text) UTF16=$($focus.Start)..$($focus.End) phoneSymbols=$($binding.Token.EmissionStart)..$($binding.Token.EmissionEnd) relations=$($edges.Count)"
}finally{$a.Dispose()}
$times=[Collections.Generic.List[double]]::new()
for($i=0;$i -lt 30;$i++){$sw.Restart();$c=Get-StudentComposition 'She might not buy the book. The cat waited.';$a=New-StudentLinguisticAttention $c;[void]$a.Unmarked();$a.Dispose();$times.Add($sw.Elapsed.TotalMilliseconds)}
$times.Sort();"COLD composition_ms=$cold; warm composition/attention/disposal median_ms=$($times[15]) n=$($times.Count); model file present=$([IO.File]::Exists($ModelPath))"
