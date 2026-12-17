# Install a pinned Minecraft 26.3 profile using the official LiquidLauncher.
[CmdletBinding()]
param(
    [switch]$InstallLauncher,
    [string]$ScaffoldJar
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if ($env:OS -ne 'Windows_NT') { throw 'This setup is for Windows.' }
if ($PSVersionTable.PSVersion.Major -lt 5) { throw 'PowerShell 5.1 or newer required.' }

function Get-VerifiedFile($Url, $Path, $Algorithm, $Digest) {
    Invoke-WebRequest -Uri $Url -UseBasicParsing -OutFile $Path -TimeoutSec 180
    Assert-Hash $Path $Algorithm $Digest
}

function Assert-Hash($Path, $Algorithm, $Digest) {
    if ((Get-FileHash -LiteralPath $Path -Algorithm $Algorithm).Hash -ne $Digest) {
        throw "Checksum mismatch: $Path"
    }
}

function Set-Key($Object, $Key, $Value) {
    $p = $Object.PSObject.Properties[$Key]
    if ($null -eq $p) { $Object | Add-Member -NotePropertyName $Key -NotePropertyValue $Value }
    else { $p.Value = $Value }
}

function Ensure-Key($Object, $Key) {
    if ($null -eq $Object.PSObject.Properties[$Key]) { Set-Key $Object $Key ([pscustomobject]@{}) }
    $Object.PSObject.Properties[$Key].Value
}

function Get-FabricId($Path) {
    $zip = [IO.Compression.ZipFile]::OpenRead($Path)
    try {
        $entry = $zip.GetEntry('fabric.mod.json')
        if ($null -eq $entry) { return $null }
        $reader = [IO.StreamReader]::new($entry.Open())
        try { ($reader.ReadToEnd() | ConvertFrom-Json).id }
        finally { $reader.Dispose() }
    } finally { $zip.Dispose() }
}

Add-Type -AssemblyName System.IO.Compression.FileSystem
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('Liquid-Guest-' + [guid]::NewGuid())
New-Item -ItemType Directory $tmp | Out-Null
try {
    $opts = Join-Path $env:APPDATA 'CCBlueX\LiquidLauncher\data\options.json'
    if ($InstallLauncher) {
        $arch = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
        switch ($arch) {
            'AMD64' { $tag = 'x64'; $digest = '5d6b546ea6f3cb11bf9854cd4e7ea22e83918bdca44ba14e49f328876423f115' }
            'ARM64' { $tag = 'arm64'; $digest = '8ce9908481b86369809e389d2b3f477299338d49a1e3980b59664293c69c418e' }
            default { throw "No supported LiquidLauncher installer for $arch." }
        }
        $name = "LiquidLauncher_0.8.0_${tag}-setup.exe"
        $exe = Join-Path $tmp $name
        Get-VerifiedFile "https://github.com/CCBlueX/LiquidLauncher/releases/download/v0.8.0/$name" $exe SHA256 $digest
        $install = Start-Process -FilePath $exe -Wait -PassThru
        if ($install.ExitCode -ne 0) { throw "Installer exited with code $($install.ExitCode)." }
    }
    if (!(Test-Path -LiteralPath $opts -PathType Leaf)) {
        throw 'Open LiquidLauncher once, complete initial setup, then fully quit it and rerun without -InstallLauncher.'
    }
    if (Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match '^LiquidLauncher$' }) {
        throw 'Fully quit LiquidLauncher and Minecraft before applying the profile.'
    }

    $config = Get-Content -Raw -LiteralPath $opts | ConvertFrom-Json
    $data = Split-Path -Parent $opts
    if ($null -ne $config.start.PSObject.Properties['customDataPath'] -and $config.start.customDataPath) {
        $data = $config.start.customDataPath
        if (!(Test-Path -LiteralPath $data -PathType Container)) { throw 'Configured data directory was not found.' }
        $data = (Resolve-Path -LiteralPath $data).Path
    }
    $mods = Join-Path $data 'custom_mods\nextgen-26.3'

    $plan = @(
        @{ Name='EnchantOracle-0.1.0+mc26.3.jar'; Id='enchantoracle'; Algorithm='SHA512';
           Hash='67ada7e8dec55d1102d86579c2bc6cf4ba1fd812600b2024e053826d2d469c526829fcc89f9894a3b4f72679c4f679b81624df029e9b381afd5503efd0515409';
           Url='https://cdn.modrinth.com/data/TBlhk7Xr/versions/T4dJ1FMb/EnchantOracle-0.1.0%2Bmc26.3.jar' },
        @{ Name='ViaFabricPlus-5.1.4.jar'; Id='viafabricplus'; Algorithm='SHA512';
           Hash='fc3f60eb1df5a223789b986265932c30adee83baa2a191931abbd718f6bdbf5422b82584792fc84729a627a157857ad736f074fb09572938493f65e67141dfbe';
           Url='https://cdn.modrinth.com/data/rIC2XJV4/versions/SEqOLZ4C/ViaFabricPlus-5.1.4.jar' },
        @{ Name='OreMine-26.3.jar'; Id='oremine'; Algorithm='SHA256'; Hash='f7d5f12aaace997de16e6061fff121e160d5b689b99092964225e79a737a57b1';
           Local=(Join-Path $PSScriptRoot 'mods\OreMine-26.3.jar') }
    )
    if (!$ScaffoldJar) {
        $packedSlab = Join-Path $PSScriptRoot 'mods\ScaffoldSlabFix-26.3.jar'
        if (Test-Path -LiteralPath $packedSlab -PathType Leaf) { $ScaffoldJar = $packedSlab }
    }
    if ($ScaffoldJar) {
        $plan += @{ Name='ScaffoldSlabFix-26.3.jar'; Id='slabfix'; Algorithm='SHA256';
                    Hash='458ce0c2c3a5ef018362b934159ed728c61f44ab00e3ca86319cd8efcfdaf7a1';
                    Local=$ScaffoldJar }
    } else {
        Write-Warning 'ScaffoldSlabFix skipped: use -ScaffoldJar with the original file from Zac.'
    }
    if (Test-Path -LiteralPath $mods -PathType Container) {
        foreach ($file in (Get-ChildItem -LiteralPath $mods -Filter '*.jar' -File)) {
            if ($file.Name -in @($plan | ForEach-Object { $_.Name })) { continue }
            $id = Get-FabricId $file.FullName
            if ($id -eq 'baritone') { throw 'A custom Baritone JAR is present. Keep only the launcher-managed Baritone for this profile.' }
            foreach ($spec in $plan) {
                if ($id -eq $spec.Id -and $file.Name -ne $spec.Name) { throw "Another $id JAR is already present: $($file.Name)." }
            }
        }
    }

    foreach ($spec in $plan) {
        $target = Join-Path $mods $spec.Name
        $staged = Join-Path $tmp $spec.Name
        if (Test-Path -LiteralPath $target -PathType Leaf) {
            Assert-Hash $target $spec.Algorithm $spec.Hash
            $spec.Ready = $target
        } elseif ($spec.ContainsKey('Url')) {
            Get-VerifiedFile $spec.Url $staged $spec.Algorithm $spec.Hash
            $spec.Ready = $staged
        } else {
            Assert-Hash $spec.Local $spec.Algorithm $spec.Hash
            Copy-Item -LiteralPath $spec.Local -Destination $staged
            Assert-Hash $staged $spec.Algorithm $spec.Hash
            $spec.Ready = $staged
        }
        if ((Get-FabricId $spec.Ready) -ne $spec.Id) { throw "Unexpected Fabric mod ID: $($spec.Name)." }
    }

    $branches = Ensure-Key $config.version 'options'
    $nextgen = Ensure-Key $branches 'nextgen'
    $states = Ensure-Key $nextgen 'modStates'
    $customStates = Ensure-Key $nextgen 'customModStates'
    $registered = Ensure-Key $nextgen 'modrinthMods'
    if ($null -ne $registered.PSObject.Properties['26.3'] -and @($registered.'26.3').Count -gt 0) {
        throw 'This profile has Modrinth-managed additions. Use a fresh profile or review potential duplicates before rerunning.'
    }
    Set-Key $config.version 'buildId' 18603
    foreach ($name in @('Baritone','Sodium','Iris','Lithium','FerriteCore','ImmediatelyFast','Litematica','MaLiLib','Mod Menu')) {
        Set-Key $states $name $true
    }
    Set-Key $states 'ViaFabricPlus' $false
    foreach ($spec in $plan) { Set-Key $customStates ([IO.Path]::GetFileNameWithoutExtension($spec.Name)) $true }

    $optsStaged = Join-Path (Split-Path -Parent $opts) ('options.' + [guid]::NewGuid() + '.tmp')
    $backup = "$opts.before-guest-setup.$([guid]::NewGuid()).bak"
    $created = @()
    try {
        [IO.File]::WriteAllText($optsStaged, ($config | ConvertTo-Json -Depth 100), [Text.UTF8Encoding]::new($false))
        New-Item -ItemType Directory $mods -Force | Out-Null
        foreach ($spec in $plan) {
            $target = Join-Path $mods $spec.Name
            if ($spec.Ready -ne $target) {
                [IO.File]::Copy($spec.Ready, $target, $false)
                $created += $target
            }
        }
        [IO.File]::Replace($optsStaged, $opts, $backup)
    } catch {
        foreach ($file in $created) { Remove-Item -LiteralPath $file -ErrorAction SilentlyContinue }
        throw
    } finally {
        if (Test-Path -LiteralPath $optsStaged) { Remove-Item -LiteralPath $optsStaged }
    }
    Write-Host 'Pinned Nextgen 0.43.0 / Minecraft 26.3 / Fabric. Start LiquidLauncher and sign in yourself.'
    Write-Host "Mod folder: $mods"
    Write-Host 'Test #oremine diamond then #stop in a throwaway local world. Do not use automation where disallowed.'
    Write-Host "Launcher options backup: $backup (keep private, it may contain account data)."
} finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force
}
