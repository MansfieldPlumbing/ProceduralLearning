$ErrorActionPreference='Stop'
$pronounce=[Reflection.Assembly]::LoadFrom('/mnt/data/heart-runtime-20261215/portable/Phonemizer.dll').GetType('CoreDriver',$true).GetMethod('Run').CreateDelegate([Func[string,object]])
$rows=foreach($s in 'acquisition','inquiry-selection','evaluation-heldout'){$i=0;foreach($text in Get-Content "$PSScriptRoot/manifests/$s.txt"){$i++;$p=$pronounce.Invoke($text);[pscustomobject]@{Split=$s;Index=$i;Text=$text;Complete=$p.Complete;Phones=$p.KokoroPhones}}};$rows|Export-Csv "$PSScriptRoot/inventory.csv"
