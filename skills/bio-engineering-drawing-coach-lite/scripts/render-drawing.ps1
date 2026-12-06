[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$SpecPath,

    [Parameter(Mandatory = $true)]
    [string]$OutputDirectory,

    [string]$FreeCadPython = ""
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "freecad-common.ps1")
$FreeCadPython = Resolve-FreeCadPython -ExplicitPath $FreeCadPython
$resolvedSpec = (Resolve-Path -LiteralPath $SpecPath).Path
$resolvedOut = [IO.Path]::GetFullPath($OutputDirectory)
$renderer = Join-Path $PSScriptRoot "render_projection.py"

$tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$stage = Join-Path $tempRoot ("bio-drawing-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $stage | Out-Null
$stageFull = [IO.Path]::GetFullPath($stage)

try {
    $previousMplConfig = $env:MPLCONFIGDIR
    $env:MPLCONFIGDIR = Join-Path $tempRoot "bio-matplotlib-cache"
    & $FreeCadPython $renderer --spec $resolvedSpec --out-dir $stageFull
    if ($LASTEXITCODE -ne 0) {
        throw "Drawing render failed with exit code $LASTEXITCODE."
    }

    New-Item -ItemType Directory -Force -Path $resolvedOut | Out-Null
    Copy-Item -Path (Join-Path $stageFull "*") -Destination $resolvedOut -Recurse -Force
    Write-Output "Drawing artifacts copied to: $resolvedOut"
}
finally {
    if ($null -eq $previousMplConfig) {
        Remove-Item Env:MPLCONFIGDIR -ErrorAction SilentlyContinue
    } else {
        $env:MPLCONFIGDIR = $previousMplConfig
    }
    if (
        (Test-Path -LiteralPath $stageFull) -and
        $stageFull.StartsWith($tempRoot, [StringComparison]::OrdinalIgnoreCase) -and
        (Split-Path -Leaf $stageFull).StartsWith("bio-drawing-")
    ) {
        Remove-Item -LiteralPath $stageFull -Recurse -Force
    }
}
