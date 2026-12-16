# Allocation policy

The repository maintainer owns this namespace and approves changes to the registry.

1. A maintainer verifies the PEN in the IANA registry before approving activation. The activation pull request documents the public registration, changes the root status and PEN together, and keeps the entry list empty. Allocation pull requests follow activation.
2. Start an allocation request in GitHub Issues with the intended purpose, parent arc, and public description. The maintainer selects the number and confirms scope and compatibility before approving the registry pull request. Publication on the default branch records the approved allocation.
3. Preserve the active root and each issued identifier-to-OID mapping and purpose. The description records the purpose at issuance. Retire an entry by marking it deprecated and keeping it in the registry permanently. Deprecated entries cannot return to active use. Their names and numbers remain reserved.

Consumers should pin a reviewed Git commit or release and advance their pin after reviewing the registry diff.

```powershell
git clone https://github.com/bencoremans/OID.Registry.git
Set-Location OID.Registry
$reviewedCommit = '<full reviewed commit SHA>'
git show "${reviewedCommit}:registry/oids.json"
```

The validator checks structure, hierarchy, and preservation of records against a supplied base. Maintainers verify external registration and authorize allocations during review.

[IANA Private Enterprise Numbers registry](https://www.iana.org/assignments/enterprise-numbers/)
