[CmdletBinding()]
param(
    [ValidateSet('Create', 'Open', 'Build', 'Test')]
    [string]$Action = 'Open',
    [string]$VivadoBat,
    [string[]]$Testbench
)
$ErrorActionPreference = 'Stop'
if (-not $VivadoBat) {
    $command = Get-Command vivado.bat -ErrorAction SilentlyContinue
    if ($command) { $VivadoBat = $command.Source }
    elseif ($env:XILINX_VIVADO) { $VivadoBat = Join-Path $env:XILINX_VIVADO 'bin\vivado.bat' }
}
if (-not $VivadoBat -or -not (Test-Path -LiteralPath $VivadoBat -PathType Leaf)) {
    throw 'Vivado not found. Supply -VivadoBat with the full path to Vivado 2018.2 bin\vivado.bat.'
}
$scripts = @{ Create = 'create_2018.tcl'; Open = 'open_2018.tcl'; Build = 'build_2018.tcl'; Test = 'run_sim_2018.tcl' }
$mode = if ($Action -eq 'Open') { 'gui' } else { 'batch' }
$arguments = @('-mode', $mode, '-notrace', '-nojournal', '-source', (Join-Path $PSScriptRoot ('scripts\' + $scripts[$Action])))
if ($Testbench) {
    if ($Action -ne 'Test') { throw '-Testbench is available only with -Action Test.' }
    $arguments += '-tclargs'
    $arguments += $Testbench
}
Push-Location -LiteralPath $PSScriptRoot
try {
    & $VivadoBat @arguments
    if ($LASTEXITCODE -ne 0) { throw "Vivado exited with code $LASTEXITCODE. Review the console and vivado.log." }
} finally { Pop-Location }
