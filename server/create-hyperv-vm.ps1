#Requires -RunAsAdministrator
# Creates the Ubuntu VM on D: with Hyper-V and starts the Ubuntu installer.
$ErrorActionPreference = 'Stop'
$Name = 'Ubuntu-Production'
$Root = 'D:\VirtualMachines'
$Iso  = "$Root\ISO\ubuntu-24.04.5-live-server-amd64.iso"
$Sha  = '97f3d7ffb032c3eb3b23d2c8be9cc76e60c2c1f2c0146ba5ba9fe01cafae0fd8'

if (-not (Test-Path $Iso)) { throw "ISO not found: $Iso" }
if ((Get-FileHash $Iso -Algorithm SHA256).Hash -ne $Sha) { throw 'ISO checksum does not match. Download it again.' }
if (Get-VM -Name $Name -ErrorAction SilentlyContinue) { throw "A VM named $Name already exists." }

New-VM -Name $Name -Generation 2 -MemoryStartupBytes 4GB -Path $Root `
    -NewVHDPath "$Root\$Name\disk.vhdx" -NewVHDSizeBytes 60GB -SwitchName 'Default Switch' | Out-Null
Set-VMMemory -VMName $Name -DynamicMemoryEnabled $false
Set-VMProcessor -VMName $Name -Count 4
Set-VM -Name $Name -AutomaticCheckpointsEnabled $false
$dvd = Add-VMDvdDrive -VMName $Name -Path $Iso -Passthru
Set-VMFirmware -VMName $Name -SecureBootTemplate MicrosoftUEFICertificateAuthority -FirstBootDevice $dvd
Start-VM -Name $Name
vmconnect.exe localhost $Name
