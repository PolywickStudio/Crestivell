# Run with a test signing endpoint, a trusted test signer and SignTool on PATH.
param(
    [Parameter(Mandatory)][string]$Archive,
    [Parameter(Mandatory)][string]$TrustList,
    [Parameter(Mandatory)][string]$Driver
)
$ErrorActionPreference = 'Stop'
if (-not $env:CRESTIVELL_CERT_THUMBPRINT) { throw 'Set CRESTIVELL_CERT_THUMBPRINT to your test signer.' }
$cmd = Join-Path $PSScriptRoot '../cmd'
$work = Join-Path ([IO.Path]::GetTempPath()) ("Crestivell demo test " + [guid]::NewGuid())
New-Item -Path $work -ItemType Directory | Out-Null
function Change-OneByte($path, $offset) {
    $bytes = [IO.File]::ReadAllBytes($path)
    $bytes[$offset] = $bytes[$offset] -bxor 1
    [IO.File]::WriteAllBytes($path, $bytes)
}
try {
    $cases = @(
        @{demo='sign-detached'; source=$Archive; name='archive.zip'; result='archive.zip.p7s'}
        @{demo='sign-stl'; source=$TrustList; name='sample.stl'; result='sample.signed.stl'}
        @{demo='sign-vxd'; source=$Driver; name='vesamini.vxd'; result='vesamini.vxd.cat'}
    )
    foreach ($case in $cases) {
        $original = Join-Path $work $case.name
        $output = Join-Path $work $case.result
        Copy-Item -LiteralPath $case.source -Destination $original
        $hash = (Get-FileHash -LiteralPath $original).Hash
        $demo = Join-Path $cmd ($case.demo + '.cmd')
        & $demo $original
        if ($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $output)) { throw "$($case.demo) failed" }
        $signedHash = (Get-FileHash -LiteralPath $output).Hash
        & $demo $original
        if ($LASTEXITCODE -eq 0 -or (Get-FileHash -LiteralPath $output).Hash -ne $signedHash) {
            throw "$($case.demo) did not protect its existing output"
        }
        if ((Get-FileHash -LiteralPath $original).Hash -ne $hash) { throw "$($case.demo) modified its input" }
        switch ($case.demo) {
            'sign-detached' {
                Change-OneByte $original 0
                & "$cmd/crestivell.cmd" verify-detached --file $original --signature $output
                if ($LASTEXITCODE -ne 8) { throw 'Expected an invalid detached signature' }
            }
            'sign-stl' {
                Add-Type -AssemblyName System.Security
                $cms = New-Object System.Security.Cryptography.Pkcs.SignedCms
                $bytes = [IO.File]::ReadAllBytes($output)
                $cms.Decode($bytes)
                $content = $cms.ContentInfo.Content
                # Locate the embedded CTL, preserving byte offsets in a one-byte encoding.
                $latin1 = [Text.Encoding]::GetEncoding(28591)
                $offset = $latin1.GetString($bytes).IndexOf($latin1.GetString($content), [StringComparison]::Ordinal)
                if ($offset -lt 0 -or !$content.Length) { throw 'Missing signed CTL content' }
                Change-OneByte $output ($offset + $content.Length - 1)
                & signtool.exe verify /pa /q $output
                if ($LASTEXITCODE -eq 0) { throw 'Windows accepted a modified trust list' }
            }
            'sign-vxd' {
                Change-OneByte $original ([int]((Get-Item -LiteralPath $original).Length / 2))
                & signtool.exe verify /pa /q /hash SHA256 /c $output $original
                if ($LASTEXITCODE -eq 0) { throw 'Windows accepted a modified driver' }
            }
        }
        Write-Output "PASS $($case.demo): verified output, preserved input, existing output protected, one-byte edit rejected"
    }
} finally {
    # Only remove the individual fixture copies and outputs this test owns.
    foreach ($case in $cases) {
        foreach ($name in $case.name,$case.result) {
            [IO.File]::Delete((Join-Path $work $name))
        }
    }
    [IO.Directory]::Delete($work)
}
