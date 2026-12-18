# OID Registry

This registry tracks object identifier (OID) allocations under IANA Private Enterprise Number (PEN) **68148**. The active enterprise root is `1.3.6.1.4.1.68148`.

- [Official record of the root and all allocations](registry/oids.json)
- [Tree structure](docs/oid-tree.md)
- [Allocation policy](docs/allocation-policy.md)

Use PowerShell 7.4 or newer to validate a checkout. The command reads the registry and returns a nonzero exit code if validation fails.

```powershell
pwsh -NoProfile -File ./scripts/Test-OidRegistry.ps1
pwsh -NoProfile -File ./tests/Test-OidRegistry.Tests.ps1
```

Pass `-BaseRegistryPath` with a copy of the registry from the target branch to check preservation of existing allocations. Pull request validation compares with the exact base commit supplied by GitHub.
