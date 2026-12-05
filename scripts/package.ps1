param([string]$OutputDirectory = (Join-Path $PSScriptRoot '../dist'))

$ErrorActionPreference = 'Stop'
$projectDirectory = Split-Path $PSScriptRoot
Push-Location $projectDirectory
try {
    $metadataText = cargo metadata --locked --format-version 1 --filter-platform x86_64-pc-windows-msvc
    if ($LASTEXITCODE -ne 0) { throw 'Cargo metadata failed.' }
    $metadata = $metadataText | ConvertFrom-Json
    $packageDirectory = Join-Path $OutputDirectory 'input-recorder-windows-x64'
    New-Item -ItemType Directory -Force -Path $packageDirectory | Out-Null
    Copy-Item -LiteralPath (Join-Path $metadata.target_directory 'release/input-recorder.exe') -Destination $packageDirectory
    Copy-Item -LiteralPath 'LICENSE', 'README.md' -Destination $packageDirectory
    $docsDirectory = Join-Path $packageDirectory 'docs'
    New-Item -ItemType Directory -Force -Path $docsDirectory | Out-Null
    Copy-Item -LiteralPath 'docs/bundle-format.md' -Destination $docsDirectory

    $resolved = @{}
    foreach ($node in $metadata.resolve.nodes) { $resolved[$node.id] = $true }
    $noticesDirectory = Join-Path $packageDirectory 'third-party'
    New-Item -ItemType Directory -Force -Path $noticesDirectory | Out-Null
    $notices = foreach ($package in $metadata.packages | Sort-Object name, version) {
        if (!$resolved.ContainsKey($package.id) -or $package.id -eq $metadata.resolve.root) { continue }
        $crateDirectory = Split-Path $package.manifest_path
        $crateName = "$($package.name)-$($package.version)"
        $licenseFiles = @(Get-ChildItem -LiteralPath $crateDirectory -Recurse -File | Where-Object {
            $_.Name -match '(?i)license|licence|copying|copyright|^notice|^ofl\.|^ufl\.'
        })
        if ($licenseFiles.Count -eq 0) {
            $licenseFiles = @(Get-ChildItem -LiteralPath $crateDirectory -File -Filter 'README*')
        }
        $included = foreach ($file in $licenseFiles) {
            $relative = [IO.Path]::GetRelativePath($crateDirectory, $file.FullName)
            $destination = Join-Path (Join-Path $noticesDirectory $crateName) $relative
            New-Item -ItemType Directory -Force -Path (Split-Path $destination) | Out-Null
            Copy-Item -LiteralPath $file.FullName -Destination $destination
            $copied = Get-Item -LiteralPath $destination
            if ($copied.LastWriteTime.Year -lt 1980) { $copied.LastWriteTime = [datetime]'1980-01-01' }
            "$crateName/$($relative.Replace('\', '/'))"
        }
        [ordered]@{
            name = $package.name
            version = $package.version
            license = $package.license
            repository = $package.repository
            files = @($included)
        }
    }
    $notices | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $noticesDirectory 'index.json') -Encoding utf8
    $revision = git rev-parse HEAD
    if ($LASTEXITCODE -ne 0) { throw 'Cannot determine source revision.' }
    "Source: https://github.com/gumi-conqueror/input-recorder/tree/$revision" | Set-Content -LiteralPath (Join-Path $packageDirectory 'SOURCE.txt') -Encoding utf8
    $archive = Join-Path $OutputDirectory 'input-recorder-windows-x64.zip'
    # Package only application files, even if this folder was used for recording.
    $members = 'input-recorder.exe', 'LICENSE', 'README.md', 'docs', 'SOURCE.txt', 'third-party' |
        ForEach-Object { Join-Path $packageDirectory $_ }
    Compress-Archive -LiteralPath $members -DestinationPath $archive -Force
    $zip = [IO.Compression.ZipFile]::OpenRead($archive)
    try { $entries = $zip.Entries.FullName -replace '\\', '/' } finally { $zip.Dispose() }
    foreach ($link in [regex]::Matches((Get-Content -Raw -LiteralPath 'README.md'), '\]\(([^)#\s]+)')) {
        $target = ($link.Groups[1].Value -replace '^\./', '').TrimEnd('/')
        if ($target -match '^[a-z][a-z0-9+.-]*:') { continue }
        if (!($entries | Where-Object { $_ -eq $target -or $_.StartsWith("$target/", 'OrdinalIgnoreCase') })) {
            throw "README.md links '$target', but the release ZIP does not contain it. Copy it into the package at the same path and add it to the archive members."
        }
    }
    Get-Item -LiteralPath $archive | Select-Object FullName, Length
} finally {
    Pop-Location
}
