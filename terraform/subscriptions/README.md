## Starting from scratch

### Prerequisites

- You must have the role `owner` for all the radix azure subscriptions to be able to create the required azure resources

### Bootstrap base infrastructure

## Network security perimeter

Each environment (except extmon) owns one network security perimeter,
`network-perimeter-<environment>`, with a shared `defaultProfile`. Every
association is `Enforced`; `Learning` and `Audit` are not supported. Association
names equal the name of the associated resource. Associations are declared in
the module that manages the resource, never in the environment root.

| Resource | Module | Association |
| --- | --- | --- |
| Config Key Vault (`radix-config-<env>`) | `base-infrastructure` | always, named `network-perimeter-<env>` |
| Main Key Vault (`radix-keyv-<env>`) | `key-vault` | when `network_security_perimeter_enabled` is true |
| Log Analytics workspaces | `log-analytics` | only when `ampls_enabled` is true |
| Data collection endpoint | `data-collection-endpoint` | when `network_security_perimeter_enabled` is true |
| Storage accounts (`radixlog<env>`, `radixvelero<env>`) | `storageaccount-with-security-perimeter` | always |

### Log Analytics

`log-analytics` wraps `log-analytics-ampls`, which manages the workspace and
the AMPLS scoped service. Without AMPLS the workspace must stay reachable over
the internet, so the perimeter association is created only when
`ampls_enabled` is true. The module requires
`network_security_perimeter_profile_id`. Every workspace has a system-assigned
managed identity, which Azure requires for authenticated intra-perimeter access.

AMPLS is switched on per environment in `config.yaml`:

```yaml
ampls:
  ampls_enabled: true
```

When true, base-infrastructure creates the AMPLS, its private endpoint, the
Azure Monitor private DNS zones and the data collection endpoint, and disables
public ingestion and query on the workspaces. Pre-clusters links every cluster
VNet to the same zones (`module.config.private_dns_zones`), so agent traffic is
redirected to the private endpoint as soon as the clusters are applied.

### Data collection endpoint

With AMPLS, the Azure Monitor agent on each cluster must fetch its Container
Insights data collection rule through a data collection endpoint (DCE) that is
part of the AMPLS; ingestion to the workspaces needs no DCE because they are
AMPLS scoped resources themselves. `data-collection-endpoint` creates one DCE
per environment (`module.config.data_collection_endpoint_name`), adds it
to the AMPLS and associates it with the perimeter in `Enforced` mode. The
environment's base-infrastructure creates it only when `ampls_enabled` is true,
and pre-clusters looks it up and passes it to the `aks` module, which sets it on
the `MSCI-*` data collection rule and creates the `configurationAccessEndpoint`
association on the cluster. Apply base-infrastructure before pre-clusters.

Production links external Log Analytics workspaces to its AMPLS using the
`external-ampls-ids` secret in `radix-config-platform`. Set its value to a
comma-separated list of full workspace resource IDs with unique workspace names.
Whitespace is trimmed and resource ID casing is normalized for AzureRM. Invalid
IDs or duplicate workspace names fail planning. These IDs are treated as
non-sensitive Terraform instance keys. The deployment identity needs permission
to read the secret and `Microsoft.OperationalInsights/workspaces/write` on each
remote workspace, in addition to AMPLS scoped-resource permissions. Removing an
ID from the secret removes that link on the next apply, not the workspace.

### Storage accounts

`storageaccount-with-security-perimeter` wraps `storageaccount`, which manages
the account, network rules, diagnostics, backup, private endpoint, DNS record
and lifecycle policy. The wrapper adds the perimeter association and sets the
account's public network access to `SecuredByPerimeter` through
`azapi_update_resource`, because AzureRM < 5.5 only supports
`Enabled`/`Disabled`; `storageaccount` therefore ignores changes to
`public_network_access_enabled`.
Every account has a system-assigned managed identity, which Azure requires for
authenticated intra-perimeter access between associated resources.

`storageaccount-with-security-perimeter` requires AzureRM `>= 4.60.0, < 5.0.0`
and `azapi >= 2.7.0`; `storageaccount` requires AzureRM `>= 3.110.0, < 5.0.0`.

### Key Vaults

The base module associates the config Key Vault directly. The `key-vault`
module associates the main vault when `network_security_perimeter_profile_id`
is set; the base module always sets it.

### Extmon

Extmon has no perimeter. It calls `log-analytics-ampls`, `storageaccount`
and `key-vault` (without a profile ID) directly and gets no associations.

### Shared state accounts

`s940radixinfra` and `s941radixinfra` are not associated with a perimeter
through Terraform; their associations are managed manually.

### State migration

Existing UUID-suffixed associations created outside Terraform are replaced by
the named associations above. A resource can only have one association, so an
apply that creates a named association fails with
`Only 'Audit' mode can be selected for the second association pairing` until
the old one is deleted. The AzureRM provider records the association as
created even when Azure later fails it, which shows up as the same association
being planned for creation on every run.

Resources that previously lived directly in `log-analytics` and the perimeter
storage module now live in the nested `log-analytics-ampls` and `storageaccount`
modules.
States that have not yet migrated those resource addresses need a state migration
before applying; otherwise Terraform may plan to destroy and recreate resources.
Review the plan before applying.
