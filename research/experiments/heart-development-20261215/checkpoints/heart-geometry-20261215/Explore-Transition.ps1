#requires -Version 7.7
param([string]$Package='/mnt/data/phonics-direct',[string]$Destination=$PSScriptRoot)
$ErrorActionPreference='Stop'
. "$Package/Operations.ps1"
Add-Type -Path "$PSScriptRoot/Transition.cs"
$cases=[GeometryCase[]]::new(48)
for($i=1;$i -le 48;$i++){
 $stem="$Package/classroom/$i-Fused";$m=Get-Content "$stem.json" -Raw|ConvertFrom-Json
 $keys=Get-Bearings $m.Phones @{D=$m.Durations;F=$m.F0;N=$m.N}
 $flat=[string[]]::new($keys.Count*10);for($j=0;$j -lt $keys.Count;$j++){[Array]::Copy([string[]]$keys[$j],0,$flat,10*$j,10)}
 $cases[$i-1]=[GeometryCase]::new($i,$flat,[IO.File]::ReadAllBytes("$stem.bin"))
}
[TransitionStudy]::new($cases).Run($Destination)
