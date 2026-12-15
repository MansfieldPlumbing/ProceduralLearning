$ErrorActionPreference='Stop'
$p='/mnt/data/heart-runtime-20261215/portable/Phonemizer.dll'
$pronounce=[Reflection.Assembly]::LoadFrom($p).GetType('CoreDriver',$true).GetMethod('Run').CreateDelegate([Func[string,object]])
foreach($text in 'Say cab again.','Say cam again.','Say rib again.','Say rim again.','Say bead again.','Say bean again.','Say bid again.','Say bin again.','Say bag again.','Say bang again.','Say rig again.','Say ring again.'){ $r=$pronounce.Invoke($text); "$text | $($r.KokoroPhones) | $($r.Complete)" }
