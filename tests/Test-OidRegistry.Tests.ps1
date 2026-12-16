#Requires -Version 7.4
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$validator = Join-Path $PSScriptRoot '../scripts/Test-OidRegistry.ps1'
$directory = New-Item -ItemType Directory -Path (Join-Path ([IO.Path]::GetTempPath()) "oid-registry-$([guid]::NewGuid())")
$candidatePath = Join-Path $directory.FullName 'candidate.json'
$basePath = Join-Path $directory.FullName 'base.json'

# In-memory synthetic data for grammar and comparison tests.
$fixturePen = [string] ([uint32]::MaxValue - 1)
$fixtureRoot = "1.3.6.1.4.1.$fixturePen"
$script:passed = 0

function New-Registry {
    return @{
        schemaVersion = 1
        root = @{ status = 'active'; pen = $fixturePen }
        entries = @(
            @{ id = 'fixture-child'; oid = "$fixtureRoot.8.2"; status = 'active'; description = 'Fixture child' }
            @{ id = 'fixture-parent'; oid = "$fixtureRoot.8"; status = 'active'; description = 'Fixture parent' }
            @{ id = 'fixture-retired'; oid = "$fixtureRoot.9"; status = 'deprecated'; description = 'Fixture retired' }
        )
    }
}

function Assert-Case {
    param([string] $Name, $Candidate, $Base, [string] $ExpectedError)

    $Candidate | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $candidatePath
    $arguments = @{ RegistryPath = $candidatePath }
    if ($null -ne $Base) {
        $Base | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $basePath
        $arguments.BaseRegistryPath = $basePath
    }

    $failure = $null
    try {
        $null = & $validator @arguments
    }
    catch {
        $failure = $_
    }

    if ($ExpectedError) {
        if ($null -eq $failure -or $failure.Exception.Message -notmatch $ExpectedError) {
            throw "$Name failed to reject the fixture with the expected error. Observed: $failure"
        }
    }
    elseif ($null -ne $failure) {
        throw "$Name unexpectedly failed. $failure"
    }

    $script:passed++
    Write-Output "PASS $Name"
}

try {
    $pending = @{ schemaVersion = 1; root = @{ status = 'pending'; pen = $null }; entries = @() }
    Assert-Case 'Pending release' $pending
    $activated = New-Registry
    $activated.entries = @()
    Assert-Case 'Empty activation' $activated $pending
    Assert-Case 'Activated hierarchy in arbitrary order' (New-Registry) $activated
    Assert-Case 'Allocation alongside activation rejected' (New-Registry) $pending 'separate reviewed change'

    $candidate = New-Registry
    $candidate.entries[0].status = 'deprecated'
    Assert-Case 'Retirement' $candidate (New-Registry)
    $candidate.entries[0].description = 'Unrelated purpose'
    Assert-Case 'Redefinition through description rejected' $candidate (New-Registry) 'retain its purpose'

    $candidate = New-Registry
    $candidate.root.status = 'pending'
    Assert-Case 'Pending numbers rejected' $candidate -ExpectedError 'schema'
    $candidate.root.pen = $null
    Assert-Case 'Pending entries rejected' $candidate -ExpectedError 'schema'

    $candidate = New-Registry
    $candidate.root.pen = '32473'
    Assert-Case 'Documentation PEN rejected' $candidate -ExpectedError 'assignable range'
    $candidate.root.pen = [string] [uint32]::MaxValue
    Assert-Case 'Out of range PEN rejected' $candidate -ExpectedError 'assignable range'

    $candidate = New-Registry
    $candidate.entries[0].oid = "$fixtureRoot.80.2"
    Assert-Case 'Missing immediate parent rejected' $candidate -ExpectedError 'no registered immediate parent'
    $candidate.entries[0].oid = "$($fixtureRoot)0.8.2"
    Assert-Case 'Adjacent enterprise root rejected' $candidate -ExpectedError 'outside the enterprise root'
    $candidate.entries[0].oid = "$fixtureRoot.8.02"
    Assert-Case 'Leading zero rejected' $candidate -ExpectedError 'schema'

    $candidate = New-Registry
    $candidate.entries[0].oid = $candidate.entries[1].oid
    Assert-Case 'Duplicate OID rejected' $candidate -ExpectedError 'duplicate OID'
    $candidate = New-Registry
    $candidate.entries[0].id = $candidate.entries[1].id
    Assert-Case 'Duplicate identifier rejected' $candidate -ExpectedError 'duplicate identifier'

    $candidate = New-Registry
    $candidate.entries[1].status = 'deprecated'
    Assert-Case 'Active child under deprecated parent rejected' $candidate -ExpectedError 'deprecated parent'

    $candidate = New-Registry
    $candidate.entries[2].id = 'fixture-renamed'
    Assert-Case 'Deprecated OID reuse rejected' $candidate (New-Registry) 'must remain'
    $candidate = New-Registry
    $candidate.entries[2].oid = "$fixtureRoot.10"
    Assert-Case 'Deprecated identifier renumbering rejected' $candidate (New-Registry) 'must retain its OID'
    $candidate = New-Registry
    $candidate.entries[2].status = 'active'
    Assert-Case 'Reactivation rejected' $candidate (New-Registry) 'cannot be reactivated'
    Assert-Case 'Root reset rejected' $pending (New-Registry) 'root must be retained'

    '{"schemaVersion":1,"root":{"status":"pending","pen":null,"pen":null},"entries":[]}' |
        Set-Content -LiteralPath $candidatePath
    $failure = $null
    try {
        $null = & $validator -RegistryPath $candidatePath
    }
    catch {
        $failure = $_
    }
    if ($null -eq $failure -or $failure.Exception.Message -notmatch 'duplicate JSON property') {
        throw "Duplicate JSON property fixture failed. Observed: $failure"
    }
    $script:passed++
    Write-Output 'PASS Duplicate JSON property rejected'
}
finally {
    foreach ($file in @($candidatePath, $basePath)) {
        if (Test-Path -LiteralPath $file) {
            Remove-Item -LiteralPath $file
        }
    }
    Remove-Item -LiteralPath $directory.FullName
}

Write-Output "$script:passed fixtures passed."
