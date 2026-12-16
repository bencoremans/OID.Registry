# OID Registry

This repository records object identifier (OID) allocations under a single IANA Private Enterprise Number (PEN). The registry is pending and contains no assigned numbers.

- [Machine-readable registry](registry/oids.json)
- [Tree structure](docs/oid-tree.md)
- [Allocation policy](docs/allocation-policy.md)

Use PowerShell 7.4 or newer to validate a checkout. The command reads the registry and returns a nonzero exit code if validation fails.

```powershell
pwsh -NoProfile -File ./scripts/Test-OidRegistry.ps1
pwsh -NoProfile -File ./tests/Test-OidRegistry.Tests.ps1
```

Pass `-BaseRegistryPath` with a copy of the registry from the target branch to check preservation of existing allocations. Pull request validation compares with the exact base commit supplied by GitHub.
