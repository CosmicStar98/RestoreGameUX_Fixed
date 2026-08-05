function Add-LegacyGame {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Title,

        [Parameter(Mandatory)]
        [string]$ExePath,

        [Parameter(Mandatory=$false)]
        [switch]$AllUsers
    )

    if (-not (Test-Path $ExePath)) { throw "Exe not found: $ExePath" }

    $instanceGuid = "{$([guid]::NewGuid())}"
    $applicationId = "{$([guid]::NewGuid())}"
    $installDir   = (Split-Path $ExePath -Parent) + '\'
    $regRoot = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\$instanceGuid"

    New-Item -Path $regRoot -Force | Out-Null
    New-ItemProperty $regRoot -Name "Title" -Value $Title -PropertyType String -Force | Out-Null
    New-ItemProperty $regRoot -Name "ConfigInstallType" -Value "2" -PropertyType String -Force | Out-Null
    New-ItemProperty $regRoot -Name "ConfigApplicationPath" -Value $installDir -PropertyType String -Force | Out-Null
    New-ItemProperty $regRoot -Name "ConfigGDFBinaryPath" -Value $ExePath -PropertyType String -Force | Out-Null
    New-ItemProperty $regRoot -Name "AppExePath" -Value $ExePath -PropertyType String -Force | Out-Null
    New-ItemProperty $regRoot -Name "ApplicationId" -Value $applicationId -PropertyType String -Force | Out-Null
    New-ItemProperty $regRoot -Name "GDFVersion" -PropertyType DWord -Value 2 -Force | Out-Null

    $base = if ($AllUsers) { "$env:ProgramData\Microsoft\Windows\GameExplorer" }
            else           { "$env:APPDATA\Microsoft\Windows\GameExplorer" }
    $taskDir = Join-Path $base "$instanceGuid\PlayTasks\0"
    New-Item -ItemType Directory -Path $taskDir -Force | Out-Null

    $targetRegPath = "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\$($instanceGuid)\PlayTasks\0"

    & reg.exe add $targetRegPath /v "Name" /t REG_SZ /d "Play" /f /reg:64 | Out-Null
    & reg.exe add $targetRegPath /v "Path" /t REG_SZ /d "$($ExePath)" /f /reg:64 | Out-Null

    $wsh = New-Object -ComObject WScript.Shell
    $sc = $wsh.CreateShortcut((Join-Path $taskDir "Play.lnk"))
    $sc.TargetPath = $ExePath
    $sc.WorkingDirectory = $installDir
    $sc.Save()

    Write-Host "Added '$Title' as $instanceGuid"
    return $instanceGuid
}

function Remove-LegacyGame {
    param([Parameter(Mandatory)][string]$InstanceGuid, [switch]$AllUsers)
    Remove-Item "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameUX\Games\$InstanceGuid" -Recurse -Force -ErrorAction SilentlyContinue
    $base = if ($AllUsers) { "$env:ProgramData\Microsoft\Windows\GameExplorer" } else { "$env:APPDATA\Microsoft\Windows\GameExplorer" }
    Remove-Item (Join-Path $base $InstanceGuid) -Recurse -Force -ErrorAction SilentlyContinue
}