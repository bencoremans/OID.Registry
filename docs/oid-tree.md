# OID tree

The active enterprise root is `1.3.6.1.4.1.68148`. It combines the private enterprise prefix `1.3.6.1.4.1` with PEN `68148`. In the [registry](../registry/oids.json), `root` identifies this permanent root and `entries` lists the allocations beneath it.

Each entry has a stable lowercase identifier, a canonical dotted-decimal OID, a status, and a public description. The immediate parent of every entry is either the enterprise root or another registered entry. An active entry requires an active parent. Deprecating an arc therefore also requires deprecating all active descendants.

[Allocation policy](allocation-policy.md) · [JSON schema](../schemas/oids.schema.json)
