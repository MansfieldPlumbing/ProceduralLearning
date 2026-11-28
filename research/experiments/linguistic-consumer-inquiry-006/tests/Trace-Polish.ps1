param([string]$Root,[string]$Source)
$ErrorActionPreference='Stop'
$asm=[Reflection.Assembly]::LoadFrom((Join-Path $Root 'lib/Dev.MansfieldPlumbing.English.Driver.5DF96F16D24C38A0.dll'))
$t=[IO.File]::ReadAllText($Source);$p=$t.Substring($t.IndexOf('  Alice was beginning',[StringComparison]::Ordinal)).Split("`n`n",[StringSplitOptions]::RemoveEmptyEntries)[8]
[CorePolish].GetMethods()|Where-Object {$_.Name -in 'Resolve','Apply'}|ForEach-Object {"METHOD $_"}
$phonics=$asm.GetType('CorePhonics');"PHONICS $phonics";if($phonics){$phonics.GetFields()|Where-Object Name -eq 'Trained'|ForEach-Object {"TRAINED $($_.GetValue($null))"}}
$e=[CoreEngine]::new();$e.Polish=$false;$e.Scan($p);$r=$e.Result($p);$sw=[Diagnostics.Stopwatch]::StartNew()
for($i=0;$i -lt $r.Tokens.Length;$i++){
    if($e.Occurrences[$i].Kind -eq 'Boundary'){continue}
    "BEFORE $i $($r.Tokens[$i].Word) state=$($r.Tokens[$i].Status)"
    $sw.Restart();[CorePolish]::Resolve($e,$r.Tokens,$i);"AFTER $i $($r.Tokens[$i].PronunciationSource) ms=$($sw.Elapsed.TotalMilliseconds)"
}
