#requires -Version 7.7
$ErrorActionPreference='Stop'
. "$PSScriptRoot/PhaseGesture.ps1"
$code=[Convert]::FromBase64String([IO.File]::ReadAllText("$PSScriptRoot/control.b64.txt"))
$codeHash=[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($code))
if($code.Length -ne 1028 -or $codeHash -cne '2AA3FD177E38113BB75F53B7DC5592B39C30159AFC6F1A3D8C49EB152AE0C651'){throw 'Control integrity'}
$x=[float[]]::new(512*16)
Add-PhaseGesture $x 16 4 8 $code
$buf=[byte[]]::new($x.Length*4)
[Buffer]::BlockCopy($x,0,$buf,0,$buf.Length)
$hash=[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($buf))
if($hash -cne 'E6848202153376B1AB601E87B7535CBA35D62C64C8E26A78B1CA93EC92007F17'){throw 'Gesture arithmetic differs'}
[pscustomobject]@{ControlBytes=$code.Length;ControlHash=$codeHash;FieldHash=$hash;Result='Pass';Scope='Zero-field arithmetic witness, not acoustic qualification'}
