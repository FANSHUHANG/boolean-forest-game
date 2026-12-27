param([string]$VivadoBat)
& (Join-Path $PSScriptRoot 'Invoke-Vivado2018.ps1') -Action Build -VivadoBat $VivadoBat
