function Resolve-FreeCadPython {
    [CmdletBinding()]
    param(
        [string]$ExplicitPath = ""
    )

    $ErrorActionPreference = "Stop"
    $candidates = New-Object System.Collections.Generic.List[string]

    function Add-Candidate {
        param([string]$Path)
        if ([string]::IsNullOrWhiteSpace($Path)) {
            return
        }
        $expanded = [Environment]::ExpandEnvironmentVariables($Path.Trim().Trim('"'))
        [void]$candidates.Add($expanded)
    }

    function Test-FreeCadPython {
        param([string]$Path)
        return (
            -not [string]::IsNullOrWhiteSpace($Path) -and
            (Test-Path -LiteralPath $Path -PathType Leaf) -and
            ((Split-Path -Leaf $Path) -ieq "python.exe")
        )
    }

    if (-not [string]::IsNullOrWhiteSpace($ExplicitPath)) {
        Add-Candidate $ExplicitPath
        $explicitExpanded = [Environment]::ExpandEnvironmentVariables(
            $ExplicitPath.Trim().Trim('"')
        )
        if (Test-FreeCadPython $explicitExpanded) {
            return (Resolve-Path -LiteralPath $explicitExpanded).Path
        }
        throw "The -FreeCadPython path is invalid: $explicitExpanded"
    }

    if (-not [string]::IsNullOrWhiteSpace($env:FREECAD_PYTHON)) {
        Add-Candidate $env:FREECAD_PYTHON
    }

    $pathCommand = Get-Command "freecadcmd.exe" -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if ($null -ne $pathCommand) {
        Add-Candidate (Join-Path (Split-Path -Parent $pathCommand.Source) "python.exe")
    }

    $startMenuRoots = @(
        (Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs"),
        (Join-Path $env:ProgramData "Microsoft\Windows\Start Menu\Programs")
    )
    $shortcutShell = New-Object -ComObject WScript.Shell
    foreach ($root in $startMenuRoots) {
        if (-not (Test-Path -LiteralPath $root)) {
            continue
        }
        $shortcuts = Get-ChildItem -LiteralPath $root -Recurse -Filter "*.lnk" `
            -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -like "*FreeCAD*" }
        foreach ($shortcut in $shortcuts) {
            try {
                $target = $shortcutShell.CreateShortcut($shortcut.FullName).TargetPath
                if (-not [string]::IsNullOrWhiteSpace($target)) {
                    Add-Candidate (Join-Path (Split-Path -Parent $target) "python.exe")
                }
            }
            catch {
                Write-Verbose "Could not resolve shortcut: $($shortcut.FullName)"
            }
        }
    }

    $registryRoots = @(
        "HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*"
    )
    $uninstallEntries = Get-ItemProperty -Path $registryRoots -ErrorAction SilentlyContinue |
        Where-Object { $_.DisplayName -like "*FreeCAD*" }
    foreach ($entry in $uninstallEntries) {
        if (-not [string]::IsNullOrWhiteSpace($entry.InstallLocation)) {
            Add-Candidate (Join-Path $entry.InstallLocation "bin\python.exe")
        }
        if (-not [string]::IsNullOrWhiteSpace($entry.DisplayIcon)) {
            $iconPath = ($entry.DisplayIcon -split ",")[0].Trim().Trim('"')
            if (-not [string]::IsNullOrWhiteSpace($iconPath)) {
                Add-Candidate (Join-Path (Split-Path -Parent $iconPath) "python.exe")
            }
        }
    }

    $commonPatterns = @(
        (Join-Path $env:ProgramFiles "FreeCAD*\bin\python.exe"),
        (Join-Path ${env:ProgramFiles(x86)} "FreeCAD*\bin\python.exe"),
        (Join-Path $env:LOCALAPPDATA "Programs\FreeCAD*\bin\python.exe"),
        (Join-Path $env:LOCALAPPDATA "FreeCAD*\bin\python.exe")
    )
    foreach ($pattern in $commonPatterns) {
        if ([string]::IsNullOrWhiteSpace($pattern)) {
            continue
        }
        $matches = Get-ChildItem -Path $pattern -File -ErrorAction SilentlyContinue
        foreach ($match in $matches) {
            Add-Candidate $match.FullName
        }
    }

    foreach ($candidate in ($candidates | Select-Object -Unique)) {
        if (Test-FreeCadPython $candidate) {
            Write-Verbose "Using FreeCAD Python: $candidate"
            return (Resolve-Path -LiteralPath $candidate).Path
        }
    }

    throw @"
FreeCAD Python was not found.

Use one of these options:
1. Install FreeCAD.
2. Set FREECAD_PYTHON to the full python.exe path.
3. Pass -FreeCadPython "C:\path\to\FreeCAD\bin\python.exe".
"@
}
