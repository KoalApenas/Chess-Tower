# Windows PowerShell 5.1 or PowerShell 7. Installs only in the project directory.
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
Add-Type -AssemblyName System.IO.Compression.FileSystem
$tools = Join-Path (Split-Path -Parent $PSScriptRoot) 'tools'
[void][IO.Directory]::CreateDirectory($tools)

function Install-ChessRuntime($file, $uri, $sha256) {
    $archive = Join-Path $tools $file
    if (!(Test-Path -LiteralPath $archive -PathType Leaf) -or (Get-FileHash -LiteralPath $archive).Hash -ne $sha256) {
        Write-Host "Baixando $file..."
        $ProgressPreference = 'SilentlyContinue'
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $uri -OutFile $archive -UseBasicParsing
        if ((Get-FileHash -LiteralPath $archive).Hash -ne $sha256) {
            throw "SHA-256 incorreto em $file. Download recusado."
        }
    }

    # Only read the pinned upstream archives. Preserve their sources and licenses.
    $zip = [IO.Compression.ZipFile]::OpenRead($archive)
    try {
        foreach ($entry in $zip.Entries) {
            if (!$entry.Name) { continue }
            $name = $entry.FullName.Replace('stockfish-windows-x86-64-universal.exe', 'stockfish.exe')
            $path = Join-Path $tools $name
            if ((Test-Path -LiteralPath $path -PathType Leaf) -and (Get-Item -LiteralPath $path).Length -eq $entry.Length) {
                continue
            }
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path))
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $path, $true)
        }
    }
    finally { $zip.Dispose() }
}

Install-ChessRuntime 'love.zip' 'https://github.com/love2d/love/releases/download/11.5/love-11.5-win64.zip' 'BA6E56BE2685E53C817749C4A5007F51137136FE5A3AB64920508BABC2E74369'
Install-ChessRuntime 'stockfish.zip' 'https://github.com/official-stockfish/Stockfish/releases/download/sf_19/stockfish-windows-x86-64-universal.zip' '3C8BF1F9EA66A09350A40DF4F632288285AC206D99F33AB5842C408FC30B48A7'
Write-Host 'LOVE 11.5 e Stockfish 19 prontos.'
