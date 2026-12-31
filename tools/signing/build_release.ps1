<#
Builds the Play Store bundle with your upload key, then checks it.

    powershell -ExecutionPolicy Bypass -File tools\signing\build_release.ps1

Asks for the password without showing it. The password is never written to a file
or to the command history: it is an environment variable of this process only, and
is removed when the build ends. See docs/releases/ANDROID_SIGNING.md.
#>
param(
    [string]$KeyFile = "$HOME\bopbop-keys\upload.p12",
    [string]$Alias = 'upload',
    [SecureString]$Password
)
$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $KeyFile -PathType Leaf)) { throw "There is no key file at $KeyFile" }
if (-not $Password) { $Password = Read-Host 'Upload key password' -AsSecureString }

$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$previousJava = $env:JAVA_TOOL_OPTIONS
Push-Location $repo
try {
    # Java cannot open its local connection when the user folder contains a space.
    if (-not $env:JAVA_TOOL_OPTIONS -and $HOME.Contains(' ') -and -not $repo.Contains(' ')) {
        New-Item -ItemType Directory -Force "$repo\build" | Out-Null
        $env:JAVA_TOOL_OPTIONS = "-Djdk.net.unixdomain.tmpdir=$repo\build"
    }
    $plain = [Net.NetworkCredential]::new('', $Password).Password
    $env:BOPBOP_STORE_FILE = (Resolve-Path -LiteralPath $KeyFile).Path
    $env:BOPBOP_STORE_PASSWORD = $plain
    $env:BOPBOP_KEY_ALIAS = $Alias
    $env:BOPBOP_KEY_PASSWORD = $plain # This kind of key file has one password.
    flutter build appbundle --release
    if ($LASTEXITCODE -ne 0) { throw 'The build failed. Nothing is ready to upload.' }
} finally {
    $plain = $null
    Remove-Item Env:BOPBOP_STORE_FILE, Env:BOPBOP_STORE_PASSWORD, Env:BOPBOP_KEY_ALIAS, Env:BOPBOP_KEY_PASSWORD -ErrorAction SilentlyContinue
    $env:JAVA_TOOL_OPTIONS = $previousJava
    Pop-Location
}
node "$repo\tools\verify_release.mjs"
exit $LASTEXITCODE
