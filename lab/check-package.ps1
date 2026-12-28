# Check the .love appended to both Windows executables and run the packaged
# headless tests in a new, never-activated Win32 desktop.
param([Parameter(Mandatory)][string]$Package)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/private-desktop.ps1"
$root=Split-Path -Parent $PSScriptRoot
$file=(Get-Item -LiteralPath $Package).FullName
$session=Join-Path $root ('build/lab/package_'+[guid]::NewGuid().ToString('N'))
$dir=Join-Path $session 'Chess Tower'
$bundle=Join-Path $root 'build/Chess Tower.love'
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::ExtractToDirectory($file,$session)
foreach($path in 'README.md','love.dll','licenses/love.txt','tools/stockfish/stockfish.exe','tools/stockfish/Copying.txt') {
    if (!(Test-Path -LiteralPath (Join-Path $dir $path))) { throw "Missing in package: $path" }
}
if ((Get-FileHash -LiteralPath "$dir/tools/stockfish/stockfish.exe").Hash -ne
    (Get-FileHash -LiteralPath "$root/tools/stockfish/stockfish.exe").Hash) { throw 'Stockfish mismatch' }
$gameHash=(Get-FileHash -LiteralPath $bundle).Hash
foreach ($name in 'Chess Tower.exe','Chess Tower Console.exe') {
    $stream=[IO.File]::OpenRead((Join-Path $dir $name))
    try {
        $runtime=if ($name -match 'Console') { 'lovec.exe' } else { 'love.exe' }
        $stream.Position=(Get-Item -LiteralPath "$root/tools/love-11.5-win64/$runtime").Length
        if ((Get-FileHash -InputStream $stream).Hash -ne $gameHash) { throw "Bundle mismatch in $name" }
    } finally { $stream.Dispose() }
}
$archive=[IO.Compression.ZipFile]::OpenRead($bundle)
try {
    foreach ($item in $archive.Entries) {
        if ($item.FullName -notmatch '^(src/|assets/|tests/|main\.lua$|conf\.lua$)') { throw "Unexpected $($item.FullName)" }
        $stream=$item.Open()
        try { $hash=(Get-FileHash -InputStream $stream).Hash } finally { $stream.Dispose() }
        if ($hash -ne (Get-FileHash -LiteralPath (Join-Path $root $item.FullName)).Hash) { throw "Stale $($item.FullName)" }
    }
    Write-Output "OK  $($archive.Entries.Count) embedded files, both executables and Stockfish."
} finally { $archive.Dispose() }
$old=$env:STOCKFISH_PATH
try {
    $env:STOCKFISH_PATH=Join-Path $dir 'tools/stockfish/stockfish.exe'
    $null=Invoke-PrivateChessDesktop -Executable "$dir/Chess Tower Console.exe" -WorkingDirectory $dir -TimeoutSeconds 240 -Portable
    Write-Output "OK  Packaged game, TCP, cards, campaign and engine in private desktop."
} finally { $env:STOCKFISH_PATH=$old }
Get-FileHash -LiteralPath $file
