# Disposable hosted Windows runner ONLY. No production key, feed or upload.
$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_ENVIRONMENT -ne 'github-hosted' -or $env:RUNNER_OS -ne 'Windows') {
    throw 'This smoke test requires a disposable GitHub-hosted Windows runner'
}
$root = Split-Path $PSScriptRoot -Parent
$temp = Join-Path $env:RUNNER_TEMP ('app033-managed-smoke-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $temp | Out-Null
$reg = 'HKCU:\Software\APP-033\BlackCutPrint'
$installed = Join-Path $env:LOCALAPPDATA 'Programs\BlackCutPrint\BlackCutPrint.exe'
function Get-Machine([string]$path) {
    $bytes = [IO.File]::ReadAllBytes($path)
    if ($bytes.Length -lt 64 -or $bytes[0] -ne 77 -or $bytes[1] -ne 90) { return 0 }
    $offset = [BitConverter]::ToInt32($bytes, 60)
    if ($offset -lt 64 -or $offset -gt ($bytes.Length - 6) -or [BitConverter]::ToUInt32($bytes, $offset) -ne 0x4550) { return 0 }
    return [BitConverter]::ToUInt16($bytes, ($offset + 4))
}
try {
    $archive = Join-Path $temp 'official'
    & (Join-Path $PSScriptRoot 'prepare_winsparkle.ps1') -Destination $archive | Out-Null
    $dlls = @(Get-ChildItem -LiteralPath $archive -Recurse -File -Filter WinSparkle.dll |
        Where-Object { (Get-Machine $_.FullName) -eq 0x8664 })
    if ($dlls.Count -ne 1) { throw 'Expected exactly one official AMD64 DLL' }
    $tools = @(Get-ChildItem -LiteralPath $archive -Recurse -File -Filter winsparkle-tool.exe)
    $tools64 = @($tools | Where-Object { (Get-Machine $_.FullName) -eq 0x8664 })
    if ($tools64.Count -eq 1) { $tool = $tools64[0].FullName }
    elseif ($tools.Count -eq 1) { $tool = $tools[0].FullName }
    else { throw 'Cannot identify official signing tool' }
    $licenses = @(Get-ChildItem -LiteralPath $archive -Recurse -File |
        Where-Object { $_.Name -eq 'COPYING' } |
        Sort-Object { $_.FullName.Length })
    if ($licenses.Count -lt 1) { throw 'Official license not found' }
    $license = $licenses[0].FullName
    $iscc = Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'
    if (!(Test-Path -LiteralPath $iscc)) { throw 'Hosted runner Inno Setup 6 missing' }

    $key = Join-Path $temp 'disposable.key'
    $lines = @(& $tool generate-key --file $key 2>&1)
    if ($LASTEXITCODE -ne 0) { throw 'Test key generation failed' }
    $pub = @($lines | ForEach-Object { if ($_ -match '^Public key: ([A-Za-z0-9+/]{43}=)$') { $Matches[1] } })
    if ($pub.Count -ne 1) { throw 'Cannot read disposable public key' }
    $publicKey = $pub[0]
    $dll = $dlls[0].FullName
    $sha = (Get-FileHash -LiteralPath $dll -Algorithm SHA256).Hash
    & (Join-Path $PSScriptRoot 'build_managed.ps1') -PublicKey $publicKey -WinSparkleDll $dll -DllSha256 $sha -WinSparkleLicense $license -Iscc $iscc -StagingFeedUrl 'https://example.invalid/appcast.xml' | Out-Null
    $version = python -c "import sys; sys.path.insert(0, 'app'); from version_info import APP_VERSION; print(APP_VERSION)"
    if ($LASTEXITCODE -ne 0) { throw 'Version read failed' }
    $build = python -c "import sys; sys.path.insert(0, 'app'); from update_identity import BUILD_NUMBER; print(BUILD_NUMBER)"
    if ($LASTEXITCODE -ne 0) { throw 'Build read failed' }
    $setup = Join-Path $root "dist\managed-staging\BlackCutPrint-Setup-$version.exe"
    $xml = Join-Path $temp 'appcast.xml'
    python (Join-Path $PSScriptRoot 'prepare_appcast.py') --installer $setup --tool $tool --private-key $key --public-key $publicKey --previous-build 0 --output $xml
    if ($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $xml)) { throw 'Native sign/verify failed' }
    [xml]$feed = Get-Content -LiteralPath $xml -Raw
    $sig = $feed.rss.channel.item.enclosure.GetAttribute('edSignature', 'http://www.andymatuschak.org/xml-namespaces/sparkle')
    $tampered = Join-Path $temp 'tampered.exe'
    Copy-Item -LiteralPath $setup -Destination $tampered
    $stream = [IO.File]::Open($tampered, [IO.FileMode]::Append)
    try { $stream.WriteByte(1) } finally { $stream.Dispose() }
    & $tool verify --public-key $publicKey --signature $sig $tampered | Out-Null
    if ($LASTEXITCODE -eq 0) { throw 'Native verifier accepted tampered installer' }
    Write-Output 'PASS: official ZIP hash, managed build, native signing and tamper rejection'

    if ((Test-Path $reg) -or (Test-Path $installed)) { throw 'Runner unexpectedly has an existing installation' }
    New-Item -Path $reg -Force | Out-Null
    New-ItemProperty -Path $reg -Name HighestManagedBuild -PropertyType DWord -Value ([int]$build + 1) | Out-Null
    $proc = Start-Process -FilePath $setup -ArgumentList '/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART' -PassThru -Wait
    if ($proc.ExitCode -eq 0 -or (Test-Path $installed) -or (Get-ItemProperty -Path $reg).HighestManagedBuild -ne ([int]$build + 1)) {
        throw 'Older installer was not safely refused'
    }
    Write-Output 'PASS: managed installer refuses older embedded build'
} finally {
    # Never publish the disposable key, installer, or appcast.
    Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath (Join-Path $root 'dist\managed-staging') -Recurse -Force -ErrorAction SilentlyContinue
}

# A native verifier failure was EXPECTED and asserted above. Do not propagate
# its stale LASTEXITCODE to the Actions PowerShell wrapper after a passed test.
exit 0
