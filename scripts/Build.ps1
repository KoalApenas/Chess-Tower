# Creates a fused LOVE executable and a separate console build for --server.
param([ValidatePattern('^\d+\.\d+\.\d+$')][string]$SideBySideVersion)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
& (Join-Path $PSScriptRoot 'Setup.ps1')
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$root = Split-Path -Parent $PSScriptRoot
$love = Join-Path $root 'tools\love-11.5-win64'
$bundle = Join-Path $root 'build\Chess Tower.love'
$output = Join-Path $root 'dist\Chess Tower'
if ($SideBySideVersion) { $output = "$output v$SideBySideVersion" }
$package = Join-Path $root 'dist\Chess-Tower-win64.zip'
[void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($bundle))
[void][IO.Directory]::CreateDirectory($output)

function New-ChessArchive($path) {
    return [IO.Compression.ZipArchive]::new([IO.File]::Create($path), [IO.Compression.ZipArchiveMode]::Create)
}

function Add-ChessFile($zip, $source, $name) {
    [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $source, $name.Replace('\', '/'))
}

function New-FusedGame($exe, $name) {
    $file = [IO.File]::Create((Join-Path $output $name))
    try {
        foreach ($path in @((Join-Path $love $exe), $bundle)) {
            $source = [IO.File]::OpenRead($path)
            try { $source.CopyTo($file) } finally { $source.Dispose() }
        }
    }
    finally { $file.Dispose() }
}

# Use forward slashes inside .love files, including on Windows.
$game = New-ChessArchive $bundle
try {
    foreach ($name in 'main.lua', 'conf.lua', 'src', 'assets', 'tests') {
        Get-ChildItem -LiteralPath (Join-Path $root $name) -Recurse -File | ForEach-Object {
            Add-ChessFile $game $_.FullName $_.FullName.Substring($root.Length + 1)
        }
    }
}
finally { $game.Dispose() }

New-FusedGame 'love.exe' 'Chess Tower.exe'
New-FusedGame 'lovec.exe' 'Chess Tower Console.exe'

# Explicit file list keeps local saves, tests and previous build leftovers out of the ZIP.
function Copy-ChessFile($source, $name) {
    $target = Join-Path $output $name
    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target))
    Copy-Item -LiteralPath $source -Destination $target -Force
    Add-ChessFile $zip $target "Chess Tower/$name"
}

$zip = New-ChessArchive $package
try {
    foreach ($exe in 'Chess Tower.exe', 'Chess Tower Console.exe') {
        Add-ChessFile $zip (Join-Path $output $exe) "Chess Tower/$exe"
    }
    Get-ChildItem -LiteralPath $love -Filter '*.dll' -File | ForEach-Object {
        Copy-ChessFile $_.FullName $_.Name
    }
    Copy-ChessFile (Join-Path $love 'license.txt') 'licenses/love.txt'
    Get-ChildItem -LiteralPath (Join-Path $root 'assets') -Recurse -Filter '*.txt' -File | ForEach-Object {
        Copy-ChessFile $_.FullName "licenses/$($_.Name)"
    }
    Get-ChildItem -LiteralPath $root -File | Where-Object { $_.Name -match '^(README|LICENSE)(\..+)?$' } | ForEach-Object {
        Copy-ChessFile $_.FullName $_.Name
    }
    $docs = Join-Path $root 'docs'
    if (Test-Path -LiteralPath $docs) {
        Get-ChildItem -LiteralPath $docs -Recurse -File | ForEach-Object {
            Copy-ChessFile $_.FullName $_.FullName.Substring($root.Length + 1)
        }
    }
    # Ship Stockfish straight from the verified upstream archive, including its sources.
    $stockfish = [IO.Compression.ZipFile]::OpenRead((Join-Path $root 'tools/stockfish.zip'))
    try {
        foreach ($entry in $stockfish.Entries) {
            if (!$entry.Name) { continue }
            $name = $entry.FullName.Replace('stockfish-windows-x86-64-universal.exe', 'stockfish.exe')
            $target = Join-Path $output "tools/$name"
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target))
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $target, $true)
            Add-ChessFile $zip $target "Chess Tower/tools/$name"
        }
    }
    finally { $stockfish.Dispose() }
}
finally { $zip.Dispose() }
Write-Host "Pronto: $package"
