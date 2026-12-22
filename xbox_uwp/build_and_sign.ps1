# Run in VS 2022 Developer PowerShell. The private key stays in CurrentUser\My.
[CmdletBinding()]
param(
    [string]$Godot,
    [string]$Thumbprint,
    [switch]$ValidateOnly
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$manifest = Join-Path $PSScriptRoot 'Package.appxmanifest'
[xml]$xml = Get-Content -LiteralPath $manifest -Raw
$publisher = $xml.Package.Identity.Publisher
if (!$publisher -or $xml.Package.Identity.ProcessorArchitecture -ne 'x64') { throw 'Missing publisher or x64 identity.' }
function Invoke-Checked([string]$File, [string[]]$Arguments) {
    & $File @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$File exited with code $LASTEXITCODE" }
}
function Assert-Asset([string]$Path) {
    if (!(Test-Path -LiteralPath $Path -PathType Leaf) -or (Get-Item -LiteralPath $Path).Length -eq 0) {
        throw "Missing or empty file $Path"
    }
}
foreach ($file in 'BeatParade.csproj','App.xaml','App.xaml.cs','Properties/Default.rd.xml',
    'Assets/Square150x150Logo.png','Assets/Square44x44Logo.png','Assets/SplashScreen.png','Assets/StoreLogo.png') {
    Assert-Asset (Join-Path $PSScriptRoot $file)
}
$preset = Join-Path $root 'export_presets.cfg'
$config = Get-Content -LiteralPath $preset -Raw
$web = ($config -split '(?m)(?=^\[preset\.\d+\])' | Where-Object { $_ -match '(?m)^name="Xbox Web"' } | Select-Object -First 1)
foreach ($setting in 'platform="Web"', 'variant/thread_support=false', 'xbox_uwp/www/index.html', 'beatmaps/*.json') {
    if (!$web -or !$web.Contains($setting)) { throw "Missing Xbox Web preset setting $setting" }
}
foreach ($file in 'App.xaml','BeatParade.csproj','Properties/Default.rd.xml') {
    [xml]$doc = Get-Content -LiteralPath (Join-Path $PSScriptRoot $file) -Raw
    if (!$doc.DocumentElement) { throw "Invalid XML in $file" }
}
if ($ValidateOnly) {
    Write-Host "Validated wrapper sources, preset and x64 identity for $publisher. No SDK or signing steps executed."
    return
}
if ($env:OS -ne 'Windows_NT') { throw 'Use Windows Developer PowerShell with VS 2022 and SDK 26100.' }
$msbuild = (Get-Command MSBuild.exe -ErrorAction Stop).Source
$tools = Join-Path ${env:ProgramFiles(x86)} 'Windows Kits\10\bin\10.0.26100.0\x64'
$pack = Join-Path $tools 'MakeAppx.exe'
$sign = Join-Path $tools 'SignTool.exe'
Assert-Asset $pack
Assert-Asset $sign
if ($Godot) {
    Invoke-Checked $Godot @('--headless','--path',$root,'--import')
    Invoke-Checked $Godot @('--headless','--path',$root,'--export-release','Xbox Web',(Join-Path $PSScriptRoot 'www/index.html'))
}
foreach ($ext in 'html','js','wasm','pck') { Assert-Asset (Join-Path $PSScriptRoot "www/index.$ext") }
# MSBuild must first produce a real UWP executable, XBF, resource index,
# resolved framework dependencies and a token-expanded manifest.
$work = Join-Path $PSScriptRoot ('obj\stage-' + [guid]::NewGuid().ToString('N'))
$packages = Join-Path $work 'packages'
$layout = Join-Path $work 'layout'
$out = Join-Path $PSScriptRoot 'dist'
New-Item -ItemType Directory -Path $packages,$out -Force | Out-Null
Invoke-Checked $msbuild @((Join-Path $PSScriptRoot 'BeatParade.csproj'),'/restore','/t:Rebuild',
    '/p:Configuration=Release','/p:Platform=x64','/p:GenerateAppxPackageOnBuild=true',
    '/p:AppxPackageSigningEnabled=false','/p:AppxBundle=Never','/p:UapAppxPackageBuildMode=SideloadOnly',
    "/p:AppxPackageDir=$packages/",'/p:AppxSymbolPackageEnabled=false')
$apps = @(Get-ChildItem $packages -Recurse -File -Include '*.appx','*.msix' | Where-Object { $_.FullName -notmatch '\\Dependencies\\' })
if ($apps.Count -ne 1) { throw "Expected one unsigned AppX or MSIX in $packages, found $($apps.Count)." }
Invoke-Checked $pack @('unpack','/p',$apps[0].FullName,'/d',$layout,'/o')
foreach ($file in 'AppxManifest.xml','BeatParade.exe','resources.pri','www/index.html','www/index.wasm','www/index.js','www/index.pck') {
    Assert-Asset (Join-Path $layout $file)
}
[xml]$resolved = Get-Content (Join-Path $layout 'AppxManifest.xml') -Raw
if ($resolved.Package.Identity.Publisher -ne $publisher -or $resolved.Package.Identity.ProcessorArchitecture -ne 'x64') {
    throw 'The built manifest identity does not match the signing request.'
}
# Omit package footprint files when regenerating the block map.
$payload = Join-Path $work 'payload'
New-Item -ItemType Directory $payload | Out-Null
Get-ChildItem -LiteralPath $layout -Force | Where-Object {
    $_.Name -notin '[Content_Types].xml','AppxSignature.p7x','AppxBlockMap.xml','AppxMetadata'
} | ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $payload -Recurse }
$app = Join-Path $work 'BeatParade.appx'
Invoke-Checked $pack @('pack','/l','/d',$payload,'/p',$app,'/h','SHA256','/o')
$label = 'Beat Parade Xbox Dev Mode'
if ($Thumbprint) {
    $cert = Get-Item -LiteralPath "Cert:\CurrentUser\My\$Thumbprint"
} else {
    $cert = Get-ChildItem Cert:\CurrentUser\My | Where-Object {
        $_.FriendlyName -eq $label -and $_.Subject -eq $publisher -and $_.HasPrivateKey -and $_.NotAfter -gt (Get-Date)
    } | Sort-Object NotAfter -Descending | Select-Object -First 1
    if (!$cert) {
        $cert = New-SelfSignedCertificate -Type Custom -Subject $publisher -FriendlyName $label `
            -KeyUsage DigitalSignature -KeyAlgorithm RSA -KeyLength 2048 -HashAlgorithm SHA256 `
            -KeyExportPolicy NonExportable -CertStoreLocation 'Cert:\CurrentUser\My' `
            -TextExtension @('2.5.29.37={text}1.3.6.1.5.5.7.3.3','2.5.29.19={text}') -NotAfter (Get-Date).AddYears(2)
    }
}
if (!$cert.HasPrivateKey -or $cert.Subject -ne $publisher -or $cert.NotAfter -le (Get-Date)) {
    throw 'Choose an unexpired signing certificate with a matching subject and private key.'
}
Invoke-Checked $sign @('sign','/fd','SHA256','/s','My','/sha1',$cert.Thumbprint,'/v',$app)
Export-Certificate -Cert $cert -FilePath (Join-Path $out 'BeatParade.cer') -Force | Out-Null
Copy-Item $app $out -Force
$deps = Join-Path $apps[0].DirectoryName 'Dependencies'
if (Test-Path $deps) {
    $dest = Join-Path $out 'Dependencies'
    New-Item -ItemType Directory -Path $dest -Force | Out-Null
    Get-ChildItem -LiteralPath $deps | Where-Object {
        $_.Name -in 'x64','neutral' -or $_.Extension -in '.appx','.msix'
    } | ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $dest -Recurse -Force }
}
Write-Host "Signed x64 package, public certificate and available dependencies in $out"
Write-Host "Signing thumbprint $($cert.Thumbprint)"
