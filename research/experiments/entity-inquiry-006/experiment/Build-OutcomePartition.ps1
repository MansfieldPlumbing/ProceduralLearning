param([Parameter(Mandatory)][string]$Compiler,[string]$OutputDir=$PSScriptRoot)
$ErrorActionPreference='Stop'
$tokens=$null;$errors=$null
$ast=[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot '../src/Expectations.ps1'),[ref]$tokens,[ref]$errors)
if($errors.Count){throw 'Expectation source parse error'}
$decl=@($ast.EndBlock.Statements | Where-Object {$_ -is [System.Management.Automation.Language.TypeDefinitionAst] -and $_.Name -ceq 'PerceptOutcomePartition'})
if($decl.Count -ne 1){throw 'Missing unique typed partition declaration'}
$source=Join-Path $OutputDir 'PerceptOutcomePartition.ps1';[IO.File]::WriteAllText($source,$decl[0].Extent.Text+"`n")
[void][Reflection.Assembly]::LoadFrom((Join-Path $PSHOME 'Microsoft.PowerShell.Commands.Utility.dll'))
& $Compiler -SourcePath $source -ClassName PerceptOutcomePartition -OutputPath (Join-Path $OutputDir 'PerceptOutcomePartition.dll')
