[CmdletBinding()]
param(
    [ValidatePattern('^[a-zA-Z0-9_]{1,40}$')][string]$Name = 'check',
    [ValidatePattern('^[a-zA-Z0-9_]+$')][string[]]$Suite = @('calibration'),
    [switch]$Visual,
    [switch]$Frames,
    [string]$Package,
    [ValidateRange(1,86400)][int]$TimeoutSeconds = 300
)
$ErrorActionPreference = 'Stop'
if ($Package) {
    & "$PSScriptRoot/check-package.ps1" -Package $Package
    return
}
$root = Split-Path -Parent $PSScriptRoot
. "$PSScriptRoot/private-desktop.ps1"
$dir = Join-Path $root "build/lab/$Name"
$exe = Join-Path $root 'tools/love-11.5-win64/lovec.exe'
$engine = Get-Item -LiteralPath "$root/tools/stockfish/stockfish.exe"
$vars = @{
    CT_SESSION=$Name
    CT_FRAMES=([int]$Frames.IsPresent).ToString()
    CT_SUITE=($Suite -join ' ')
    CT_VISUAL=([int]$Visual.IsPresent).ToString()
    STOCKFISH_PATH=$engine.FullName
    SDL_AUDIODRIVER='dummy'
    ALSOFT_DRIVERS='null'
}
$old = @{}
foreach ($key in $vars.Keys) { $old[$key] = [Environment]::GetEnvironmentVariable($key) }
foreach ($path in @('build','build/lab',"build/lab/$Name")) {
    $full = Join-Path $root $path
    $item = [IO.Directory]::CreateDirectory($full)
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Unsafe lab path $full" }
}
$lock = [IO.File]::Open("$dir/session.lock",'OpenOrCreate','ReadWrite','None')
try {
    $folders = @('src','tests')
    if ($Visual) { $folders += 'assets' }
    foreach ($sub in ($folders + 'captures')) {
        $folder = [IO.Directory]::CreateDirectory("$dir/$sub")
        if ($folder.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Invalid lab folder $sub" }
        if ($sub -ne 'captures') { Copy-Item -Path "$root/$sub/*" -Destination $folder.FullName -Recurse -Force }
    }
    Copy-Item -Path "$PSScriptRoot/*.lua" -Destination $dir -Force
    if (Test-Path "$PSScriptRoot/profiles") {
        Copy-Item -Path "$PSScriptRoot/profiles/*.lua" -Destination "$dir/tests" -Force
    }
    foreach ($s in $Suite) {
        if (!(Test-Path -LiteralPath "$PSScriptRoot/profiles/$s.lua") -and !(Test-Path -LiteralPath "$root/tests/$s.lua")) { throw "Unknown lab suite $s" }
    }
    foreach ($key in $vars.Keys) { [Environment]::SetEnvironmentVariable($key,$vars[$key]) }
    Set-Content -LiteralPath "$dir/console.log" -Value '' -NoNewline
    $null = Invoke-PrivateChessDesktop -Executable $exe -WorkingDirectory $dir -TimeoutSeconds $TimeoutSeconds
    if (!(Select-String -LiteralPath "$dir/console.log" -SimpleMatch 'LAB OK' -Quiet)) {
        throw "Lab did not confirm completion in $dir"
    }
} finally {
    foreach ($key in $vars.Keys) { [Environment]::SetEnvironmentVariable($key,$old[$key]) }
    $lock.Dispose()
    if (Test-Path -LiteralPath "$dir/console.log") { Get-Content -LiteralPath "$dir/console.log" -Encoding utf8 -Tail 18 }
}
