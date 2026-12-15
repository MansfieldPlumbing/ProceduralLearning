$ErrorActionPreference='Stop'
$raw=[Collections.Generic.List[byte]]::new()
foreach($id in 1,2){foreach($arm in 'Baseline','RepairLive','RepairFixed'){$b=[IO.File]::ReadAllBytes("$PSScriptRoot/ending/$id-$arm.wav");$p=[byte[]]::new($b.Length-44);[Array]::Copy($b,44,$p,0,$p.Length);$raw.AddRange($p);$raw.AddRange([byte[]]::new(38400))}}
$head=[IO.File]::ReadAllBytes("$PSScriptRoot/ending/1-Baseline.wav")[0..43];$head=[byte[]]$head;[Buffer]::BlockCopy([BitConverter]::GetBytes([int](36+$raw.Count)),0,$head,4,4);[Buffer]::BlockCopy([BitConverter]::GetBytes([int]$raw.Count),0,$head,40,4)
$stream=[IO.File]::Create("$PSScriptRoot/Ending-Compare.wav");try{$stream.Write($head);$stream.Write($raw.ToArray())}finally{$stream.Dispose()}
