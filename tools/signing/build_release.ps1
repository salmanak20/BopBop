<#
Builds the Play Store bundle with your upload key, then checks it.

    powershell -ExecutionPolicy Bypass -File tools\signing\build_release.ps1

Asks for the password without showing it. The password is never written to a file
or to the command history: it is an environment variable of this process only, and
is removed when the build ends. See docs/releases/ANDROID_SIGNING.md.

Only a bundle that passes every check is left as app-release.aab. The one that was
there before becomes app-release.previous.aab, and one that fails the checks
becomes app-release.REJECTED.aab.
#>
param(
    [string]$KeyFile = "$HOME\bopbop-keys\upload.p12",
    [string]$Alias = 'upload',
    [SecureString]$Password
)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
foreach ($tool in 'flutter', 'node', 'keytool', 'jarsigner') {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) { throw "$tool was not found. Install it, or add its folder to PATH." }
}
if (-not (Test-Path -LiteralPath $KeyFile -PathType Leaf)) { throw "There is no key file at $KeyFile" }
$KeyFile = (Resolve-Path -LiteralPath $KeyFile).ProviderPath
if ($KeyFile.StartsWith("$repo\", [StringComparison]::OrdinalIgnoreCase)) { throw 'Keep the upload key outside the project folder, so it can never be committed.' }
if (-not $Password) { $Password = Read-Host 'Upload key password' -AsSecureString }
if ($Password.Length -eq 0) { throw 'No password was given.' }

$bundle = "$repo\build\app\outputs\bundle\release\app-release.aab"
$rejected = "$repo\build\app\outputs\bundle\release\app-release.REJECTED.aab"
$previousJava = $env:JAVA_TOOL_OPTIONS
$building = $false # Until then, the bundle that is there belongs to an earlier run.
Push-Location $repo
try {
    $plain = [Net.NetworkCredential]::new('', $Password).Password
    $env:BOPBOP_STORE_FILE = $KeyFile
    $env:BOPBOP_STORE_PASSWORD = $plain
    $env:BOPBOP_KEY_ALIAS = $Alias
    $env:BOPBOP_KEY_PASSWORD = $plain # This kind of key file has one password.

    # Open the key first. Its fingerprint is compared with the finished bundle.
    $listing = (keytool -list -keystore $KeyFile -alias $Alias -storepass:env BOPBOP_STORE_PASSWORD) -join "`n"
    if ($LASTEXITCODE -ne 0) { throw "The key cannot be opened: wrong password, no key named '$Alias', or not a key file." }
    $fingerprint = [regex]::Match($listing, '([0-9A-F]{2}:){31}[0-9A-F]{2}').Value
    if (-not $fingerprint) { throw 'The key has no SHA-256 fingerprint. Check it with step 3 of the signing guide.' }
    Write-Host "Upload certificate SHA-256: $fingerprint"

    # An older bundle must not look like the result of a build that failed.
    if (Test-Path -LiteralPath $bundle) { Move-Item -Force -LiteralPath $bundle "$repo\build\app\outputs\bundle\release\app-release.previous.aab" }
    $building = $true

    # Java cannot open its local connection when the user folder contains a space.
    if (-not $env:JAVA_TOOL_OPTIONS -and $HOME.Contains(' ') -and -not $repo.Contains(' ')) {
        New-Item -ItemType Directory -Force "$repo\build" | Out-Null
        $env:JAVA_TOOL_OPTIONS = "-Djdk.net.unixdomain.tmpdir=$repo\build"
    }
    flutter build appbundle --release
    if ($LASTEXITCODE -ne 0) { throw 'The build failed. Nothing is ready to upload.' }
    # The checks do not need the password.
    $plain = $null
    Remove-Item Env:BOPBOP_STORE_PASSWORD, Env:BOPBOP_KEY_PASSWORD
    $env:JAVA_TOOL_OPTIONS = $previousJava
    node "$repo\tools\verify_release.mjs" --certificate $fingerprint
    if ($LASTEXITCODE -ne 0) { throw 'The bundle failed its checks. Do not upload it.' }
    $building = $false
} finally {
    $plain = $null
    Remove-Item Env:BOPBOP_STORE_FILE, Env:BOPBOP_STORE_PASSWORD, Env:BOPBOP_KEY_ALIAS, Env:BOPBOP_KEY_PASSWORD -ErrorAction SilentlyContinue
    $env:JAVA_TOOL_OPTIONS = $previousJava
    if ($building -and (Test-Path -LiteralPath $bundle)) { Move-Item -Force -LiteralPath $bundle $rejected }
    Pop-Location
}
