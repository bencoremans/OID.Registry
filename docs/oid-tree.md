# OID tree

The registry starts with a pending enterprise root, a null PEN, and an empty entries array. Once activated, the root is derived as `1.3.6.1.4.1.<PEN>`. The root itself is represented by the root record.

Each entry has a stable lowercase identifier, a canonical dotted-decimal OID, a status, and a public description. The immediate parent of every entry is either the enterprise root or another registered entry. An active entry requires an active parent. Deprecating an arc therefore also requires deprecating all active descendants.

[Registry source](../registry/oids.json) · [JSON schema](../schemas/oids.schema.json)
