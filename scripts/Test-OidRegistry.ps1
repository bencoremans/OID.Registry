#Requires -Version 7.4
[CmdletBinding()]
param(
    [string] $RegistryPath = (Join-Path $PSScriptRoot '../registry/oids.json'),
    [string] $BaseRegistryPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$schemaPath = Join-Path $PSScriptRoot '../schemas/oids.schema.json'

function Assert-UniqueJsonProperties {
    param([System.Text.Json.JsonElement] $Element, [string] $Label)

    if ($Element.ValueKind -eq [System.Text.Json.JsonValueKind]::Object) {
        $names = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        foreach ($property in $Element.EnumerateObject()) {
            if (-not $names.Add($property.Name)) {
                throw "$Label contains duplicate JSON property '$($property.Name)'."
            }
            Assert-UniqueJsonProperties $property.Value $Label
        }
    }

    if ($Element.ValueKind -eq [System.Text.Json.JsonValueKind]::Array) {
        foreach ($item in $Element.EnumerateArray()) {
            Assert-UniqueJsonProperties $item $Label
        }
    }
}

function Read-ValidatedRegistry {
    param([string] $Path, [string] $Label)

    $json = Get-Content -LiteralPath $Path -Raw
    $document = [System.Text.Json.JsonDocument]::Parse([string] $json, [System.Text.Json.JsonDocumentOptions]::new())
    try {
        Assert-UniqueJsonProperties $document.RootElement $Label
    }
    finally {
        $document.Dispose()
    }

    if (-not (Test-Json -Json $json -SchemaFile $schemaPath)) {
        throw "$Label does not match the OID registry schema."
    }

    $registry = ConvertFrom-Json -InputObject $json -AsHashtable
    if ($registry.root.status -eq 'active') {
        $penNumber = 0uL
        if (-not [uint64]::TryParse($registry.root.pen, [ref] $penNumber) -or
            $penNumber -gt 4294967294 -or $penNumber -eq 32473) {
            throw "$Label PEN is outside the assignable range or reserved for documentation."
        }
    }

    $byId = @{}
    $byOid = @{}
    $rootOid = "1.3.6.1.4.1.$($registry.root.pen)"

    foreach ($entry in $registry.entries) {
        if ($byId.ContainsKey($entry.id)) {
            throw "$Label contains duplicate identifier '$($entry.id)'."
        }
        if ($byOid.ContainsKey($entry.oid)) {
            throw "$Label contains duplicate OID '$($entry.oid)'."
        }
        if (-not $entry.oid.StartsWith("$rootOid.", [StringComparison]::Ordinal)) {
            throw "$Label OID '$($entry.oid)' is outside the enterprise root."
        }
        $byId[$entry.id] = $entry
        $byOid[$entry.oid] = $entry
    }

    foreach ($entry in $registry.entries) {
        $parentOid = $entry.oid.Substring(0, $entry.oid.LastIndexOf('.'))
        if ($parentOid -eq $rootOid) {
            continue
        }
        if (-not $byOid.ContainsKey($parentOid)) {
            throw "$Label OID '$($entry.oid)' has no registered immediate parent."
        }
        if ($entry.status -eq 'active' -and $byOid[$parentOid].status -eq 'deprecated') {
            throw "$Label active OID '$($entry.oid)' has a deprecated parent."
        }
    }

    return @{ Root = $registry.root; EntriesById = $byId }
}

$candidate = Read-ValidatedRegistry $RegistryPath 'Candidate registry'
if ($PSBoundParameters.ContainsKey('BaseRegistryPath')) {
    $base = Read-ValidatedRegistry $BaseRegistryPath 'Base registry'
    if ($base.Root.status -eq 'active' -and
        ($candidate.Root.status -ne 'active' -or $candidate.Root.pen -cne $base.Root.pen)) {
        throw 'The previously activated enterprise root must be retained.'
    }
    if ($base.Root.status -eq 'pending' -and $candidate.EntriesById.Count -gt 0) {
        throw 'Activate the enterprise root in a separate reviewed change before allocating entries.'
    }

    foreach ($id in $base.EntriesById.Keys) {
        $previous = $base.EntriesById[$id]
        if (-not $candidate.EntriesById.ContainsKey($id)) {
            throw "Issued identifier '$id' must remain in the registry."
        }
        $current = $candidate.EntriesById[$id]
        if ($current.oid -cne $previous.oid) {
            throw "Issued identifier '$id' must retain its OID."
        }
        if ($current.description -cne $previous.description) {
            throw "Issued identifier '$id' must retain its purpose description."
        }
        if ($previous.status -eq 'deprecated' -and $current.status -ne 'deprecated') {
            throw "Deprecated identifier '$id' cannot be reactivated."
        }
    }
}

Write-Output "Registry valid ($($candidate.Root.status), $($candidate.EntriesById.Count) entries)."
