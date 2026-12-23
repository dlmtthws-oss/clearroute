<#
    Install-ClearRoute.ps1

    Installs the full ClearRoute app as a standalone, frameless desktop app —
    a Desktop shortcut AND a Start Menu entry that launch the whole app (not
    just the Jarvis orb) in its own chromeless window.

    It uses Microsoft Edge or Google Chrome in "app mode" (--app=URL), which
    gives a window with no tabs and no address bar, so it looks and behaves
    like a native app without installing anything heavy.

    Tip: you can also install ClearRoute straight from the browser — open the
    URL in Edge/Chrome and click the install icon in the address bar ("Install
    ClearRoute"). The app ships a PWA manifest, so that gives a real OS-level
    standalone app too. This script is the one-click equivalent.

    USAGE (in Windows PowerShell, not WSL):
        # Zero-argument: uses the built-in production URL.
        powershell -ExecutionPolicy Bypass -File .\Install-ClearRoute.ps1

        # Override the URL (e.g. once you add a custom domain):
        powershell -ExecutionPolicy Bypass -File .\Install-ClearRoute.ps1 -Url "https://app.example.com"

        # optional: custom icon + custom shortcut name
        powershell -ExecutionPolicy Bypass -File .\Install-ClearRoute.ps1 -Name "ClearRoute" -IconPath "C:\path\to\clearroute.ico"

    Re-running it just overwrites the shortcuts, so it is safe to run again to
    change the URL or icon.
#>

[CmdletBinding()]
param(
    # The reachable URL of the ClearRoute app (clearroute-jxav). Defaults to the
    # project's primary domain, which loads without a Vercel login prompt.
    # (Vercel Deployment Protection is set to "all except custom domains", so
    # the long per-deployment *.vercel.app aliases are gated behind a login,
    # but this primary domain is not.) Pass -Url to override, e.g. once you
    # add a custom domain.
    [string]$Url = "https://clearroute-jxav.vercel.app",

    # Shortcut name (becomes "<Name>.lnk" on the Desktop and Start Menu).
    [string]$Name = "ClearRoute",

    # Optional path to a .ico file for the shortcut icon. If omitted, the
    # bundled clearroute.ico beside this script is used.
    [string]$IconPath = ""
)

$ErrorActionPreference = "Stop"

# Launch the full app at its root (no ?jarvis deep link — that one opens the
# orb). Everything else is the normal ClearRoute app.
$launchUrl = $Url

# Find a Chromium-based browser that supports --app mode (Edge preferred, then Chrome).
$candidates = @(
    (Join-Path $env:ProgramFiles        "Microsoft\Edge\Application\msedge.exe"),
    (Join-Path ${env:ProgramFiles(x86)} "Microsoft\Edge\Application\msedge.exe"),
    (Join-Path $env:ProgramFiles        "Google\Chrome\Application\chrome.exe"),
    (Join-Path ${env:ProgramFiles(x86)} "Google\Chrome\Application\chrome.exe"),
    (Join-Path $env:LOCALAPPDATA        "Google\Chrome\Application\chrome.exe")
)
$browser = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $browser) {
    Write-Error "Could not find Microsoft Edge or Google Chrome. Install one, or edit this script to point at your browser."
    exit 1
}

# --app gives a frameless window; --new-window opens it as its own app instance
# rather than a tab in an existing window.
$arguments = "--app=`"$launchUrl`" --new-window"

# Resolve the icon: caller-supplied, else the bundled clearroute.ico.
if (-not $IconPath) {
    $bundledIcon = Join-Path $PSScriptRoot "clearroute.ico"
    if (Test-Path $bundledIcon) { $IconPath = $bundledIcon }
}

function New-AppShortcut([string]$Path) {
    $shell    = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut($Path)
    $shortcut.TargetPath       = $browser
    $shortcut.Arguments        = $arguments
    $shortcut.WorkingDirectory = Split-Path $browser
    $shortcut.Description       = "Launch the ClearRoute app"
    if ($IconPath -and (Test-Path $IconPath)) {
        $shortcut.IconLocation = $IconPath
    } else {
        $shortcut.IconLocation = "$browser,0"
    }
    $shortcut.Save()
}

# Desktop shortcut.
$desktop    = [Environment]::GetFolderPath("Desktop")
$desktopLnk = Join-Path $desktop ("$Name.lnk")
New-AppShortcut $desktopLnk

# Start Menu shortcut (so it shows up when you search/scroll Start, like an
# installed app).
$startMenu  = [Environment]::GetFolderPath("Programs")
$startLnk   = Join-Path $startMenu ("$Name.lnk")
New-AppShortcut $startLnk

Write-Host "Installed ClearRoute as a standalone app:" -ForegroundColor Green
Write-Host "  desktop   : $desktopLnk"
Write-Host "  start menu: $startLnk"
Write-Host "  browser   : $browser"
Write-Host "  opens     : $launchUrl"
Write-Host "  icon      : $(if ($IconPath) { $IconPath } else { "$browser (browser default)" })"
Write-Host ""
Write-Host "Launch 'ClearRoute' from your Desktop or Start Menu. Sign in once and it stays signed in." -ForegroundColor Cyan
