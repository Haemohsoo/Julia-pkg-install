$ErrorActionPreference = 'Stop'
try {
    $source = (Get-Location).ProviderPath
    $folder = Get-Item -LiteralPath $source
    $sevenZip = $null
    $cmd = Get-Command 7z.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { $sevenZip = $cmd.Source }
    if (-not $sevenZip) {
        foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:ProgramW6432)) {
            if (-not $base) { continue }
            $candidate = Join-Path $base '7-Zip\7z.exe'
            if (Test-Path -LiteralPath $candidate -PathType Leaf) { $sevenZip = $candidate; break }
        }
    }
    if (-not $sevenZip) { throw '7-Zip (7z.exe) was not found. Install 7-Zip or add it to PATH.' }
    if (-not $folder.Parent) { throw 'Run this script from a folder other than a drive root.' }
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
    $archive = Join-Path $source ($folder.Name + '-' + $stamp + '.zip')
    if (Test-Path -LiteralPath $archive) { throw "Archive already exists: $archive" }
    $exclude = @('.git', '.gitignore', '.gitattributes', '.gitmodules', '.gitkeep', '.github', '.gitlab', '.gitlab-ci.yml', '.gitconfig', '.git-blame-ignore-revs', '.gitmessage', '.gitreview', 'git_push_this_foder*', 'git_push_this_folder*', 'git_pull_this_folder*', 'git_pull_this_foder*')
    $zipArgs = @('a', '-tzip', '-mx=5', '-y', $archive, '.\*')
    $zipArgs += @('-x!' + [System.IO.Path]::GetFileName($archive))
    $zipArgs += @($exclude | ForEach-Object { '-xr!' + $_ })
    Write-Host "[SOURCE] $source"
    Write-Host "[7-ZIP] $sevenZip"
    Write-Host "[OUTPUT] $archive"
    & $sevenZip @zipArgs
    if ($LASTEXITCODE -ne 0) { throw "7-Zip compression returned exit code $LASTEXITCODE. Any partial archive is retained for inspection." }
    & $sevenZip 't' $archive
    if ($LASTEXITCODE -ne 0) { throw "Archive integrity test failed: $LASTEXITCODE" }
    Write-Host "[PASS] Archive created and verified: $archive" -ForegroundColor Green
    exit 0
} catch {
    Write-Host "[ERROR] $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
