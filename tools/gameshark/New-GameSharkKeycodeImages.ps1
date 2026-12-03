[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string] $Source,

    [Parameter(Mandatory = $true)]
    [string] $Destination
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$firmware = [System.IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $Source))
if ($firmware.Length -lt 0x2FCB0) {
    throw 'The firmware is too small to contain the expected v3.30 keycode table.'
}

[byte[]] $expectedMagic = 0x80, 0x37, 0x12, 0x40
for ($index = 0; $index -lt $expectedMagic.Length; $index++) {
    if ($firmware[$index] -ne $expectedMagic[$index]) {
        throw 'The source is not a native big-endian N64 ROM image.'
    }
}

$tableOffset = 0x2FC00
$recordStride = 0x2C
$variants = @(
    @{ Cic = 6102; Record = 0; Name = 'Mario World 64 & Others' },
    @{ Cic = 6103; Record = 1; Name = 'Diddy, 1080, Banjo, Griffey' },
    @{ Cic = 6106; Record = 2; Name = "Yoshis, F-Zero, C'World" },
    @{ Cic = 6105; Record = 3; Name = 'Zelda' }
)

New-Item -ItemType Directory -Path $Destination -Force | Out-Null

$results = foreach ($definition in $variants) {
    $recordOffset = $tableOffset + ($definition.Record * $recordStride)
    $recordName = [System.Text.Encoding]::ASCII.GetString(
        $firmware, $recordOffset + 13, $recordStride - 13
    ).Split([char] 0)[0]
    if ($recordName -ne $definition.Name) {
        throw "Unexpected keycode record $($definition.Record): '$recordName'."
    }

    [byte[]] $image = $firmware.Clone()
    [System.Array]::Copy($firmware, $recordOffset, $image, 0x10, 8)

    $outputPath = Join-Path $Destination "$($definition.Cic).bin"
    [System.IO.File]::WriteAllBytes($outputPath, $image)

    [pscustomobject]@{
        Cic = $definition.Cic
        KeycodeName = $recordName
        HeaderCrc = (($image[0x10..0x17] | ForEach-Object {
            $_.ToString('X2')
        }) -join '')
        Path = (Resolve-Path -LiteralPath $outputPath).Path
        Sha256 = (Get-FileHash -LiteralPath $outputPath -Algorithm SHA256).Hash
    }
}

# Keep the default as a separate writable copy so settings changes made by
# GameShark cannot modify the archival 6102 image.
$defaultPath = Join-Path $Destination 'default.bin'
Copy-Item -LiteralPath (Join-Path $Destination '6102.bin') `
    -Destination $defaultPath -Force

$results
[pscustomobject]@{
    Cic = 'default'
    KeycodeName = 'Mario World 64 & Others'
    HeaderCrc = (($firmware[0x10..0x17] | ForEach-Object {
        $_.ToString('X2')
    }) -join '')
    Path = (Resolve-Path -LiteralPath $defaultPath).Path
    Sha256 = (Get-FileHash -LiteralPath $defaultPath -Algorithm SHA256).Hash
}
