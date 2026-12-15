# Post-hoc sensitivity analysis; these are not independently selected test windows.
$ErrorActionPreference='Stop'
Add-Type -Path '/mnt/data/heart-anatomy-20261215/Anatomy-Paired.cs'
function Read-Wave([string]$File){$b=[IO.File]::ReadAllBytes($File);if([BitConverter]::ToUInt16($b,20) -ne 3 -or [BitConverter]::ToUInt16($b,22) -ne 1 -or [BitConverter]::ToInt32($b,24) -ne 24000){throw 'Unexpected WAV'};$v=[float[]]::new(($b.Length-44)/4);[Buffer]::BlockCopy($b,44,$v,0,$b.Length-44);return ,$v}
$root="$PSScriptRoot/matched";$rows=Import-Csv "$root/matched.csv"
foreach($g in ($rows|Group-Object Case)){
 $id=$g.Name;$r=$g.Group[0];$target=Read-Wave "$root/$id-FullNasal.wav"
 foreach($radius in @(0,600,1200,2400)){
 $lo=[Math]::Max(0,300*[int]$r.First-$radius);$hi=[Math]::Min($target.Length,300*([int]$r.First+[int]$r.Count)+$radius);$bands=[AnatomyProbe]::Bands($target,$lo,$hi)
 foreach($row in $g.Group){$pcm=Read-Wave "$root/$id-$($row.Arm).wav";[pscustomobject]@{Case=$id;Arm=$row.Arm;RadiusMs=$radius/24;Reference='FullNasalFixed';BandErrorDb=[AnatomyProbe]::Distance([AnatomyProbe]::Bands($pcm,$lo,$hi),$bands);SNR=[AnatomyProbe]::SNR($target,$pcm,$lo,$hi)} }
 }
}
