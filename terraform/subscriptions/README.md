## Starting from scratch

### Prerequisites

- You must have the role `owner` for all the radix azure subscriptions to be able to create the required azure resources

### Bootstrap base infrastructure

## Network security perimeter

Each environment owns one network security perimeter,
`network-perimeter-<environment>`, with a shared `defaultProfile`. Every
association is `Enforced`, except Log Analytics associations, which use
`Learning`. Association names equal the name of the associated resource.
Associations are declared in the module that manages the resource, never in
the environment root.

| Resource | Module | Association |
| --- | --- | --- |
| Config Key Vault (`radix-config-<env>`) | `base-infrastructure` | always, named `network-perimeter-<env>` |
| Main Key Vault (`radix-keyv-<env>`) | `key-vault` | when `network_security_perimeter_enabled` is true |
| Log Analytics workspaces | `log-analytics` | only when `ampls_enabled` is true |
| Data collection endpoint | `data-collection-endpoint` | when `network_security_perimeter_enabled` is true |
| Storage accounts (`radixlog<env>`, `radixvelero<env>`) | `storageaccount` | always |
| SQL servers for `sql-radix-cost-allocation-<env>` and `sql-radix-vulnerability-scan-<env>` | `mssqldatabase` | always; each server association covers its database |

### Inbound access rules

`base-infrastructure` defines default inbound access rules that are always
applied to every environment:

- `Bouvet`, `Equinor` and `radix-github-runner` allow the CIDRs listed under
  the `bouvet`, `equinor` and `radix-runner` keys in
  `docs/infrastructure/ip-addresses.yaml` in the `equinor/radix-private`
  repository (branch `define-ip-yaml-for-terraform`). Reading the file requires
  GitHub credentials, e.g. `GITHUB_TOKEN` or a `gh auth login` session.
- `azure-container-registry` allows the `AzureContainerRegistry` service tag.

An environment can add rules with `inbound_access_rules` in the
`network_security_perimeter` variable. It is a map keyed by rule name; each
rule sets exactly one of `address_prefixes`, `service_tags` or
`subscription_ids`. Default rule names cannot be reused, so the defaults
cannot be overridden or removed.

### Log Analytics

`log-analytics` manages the workspace, AMPLS scoped service and perimeter
association directly. Without AMPLS the workspace must stay reachable over
the internet, so the perimeter association is created only when
`ampls_enabled` is true. When AMPLS is enabled, the module requires
`network_security_perimeter_profile_id`. Every workspace has a system-assigned
managed identity, which Azure requires for authenticated intra-perimeter access.

AMPLS is switched on per environment in `config.yaml`:

```yaml
ampls:
  ampls_enabled: true
```

When true, base-infrastructure creates the AMPLS, its private endpoint, the
Azure Monitor private DNS zones and the data collection endpoint. Public
ingestion and query remain enabled on the workspaces. Pre-clusters links every
cluster VNet to the same zones (`module.config.private_dns_zones`), so agent
traffic is redirected to the private endpoint as soon as the clusters are applied.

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

`storageaccount` manages the account, network rules, diagnostics, backup,
private endpoint, DNS record, lifecycle policy and perimeter association
directly. It sets the account's public network access to `SecuredByPerimeter` through
`azapi_update_resource`, because AzureRM < 5.5 only supports
`Enabled`/`Disabled`; `storageaccount` therefore ignores changes to
`public_network_access_enabled`.
Every account has a system-assigned managed identity, which Azure requires for
authenticated intra-perimeter access between associated resources.

`storageaccount` requires AzureRM `>= 4.60.0, < 5.0.0` and `azapi >= 2.7.0`.

### Key Vaults

The base module associates the config Key Vault directly. The `key-vault`
module associates the main vault when `network_security_perimeter_profile_id`
is set; the base module always sets it.

The base module requires `keyvault.secrets_user_id` to grant Key Vault Secrets
User; the principal ID may be known only after apply. When using `key-vault`
directly, omit its optional `kv_secrets_user` object to skip the assignment.

### Container registry DNS

The ACR module plans private DNS record addresses from the registry names and
configured primary and secondary regions. It verifies the endpoint's returned
DNS names match those addresses before creating records; review the module if
Azure returns additional endpoint names.

### Extmon

Extmon creates a perimeter for its storage accounts. Its Log Analytics
workspaces and Key Vault remain outside the perimeter.

### Shared state accounts

`s940radixinfra` and `s941radixinfra` are not associated with a perimeter
through Terraform; their associations are managed manually.

For global storage accounts, `storageaccount_global` creates blob diagnostics
when `log_analytics_id` is set. Setting it to null omits the diagnostic
setting, or removes an existing one. The module moves existing diagnostic
settings to their new Terraform address without recreating them.

### State migration

Existing UUID-suffixed associations created outside Terraform are replaced by
the named associations above. A resource can only have one association, so an
apply that creates a named association fails with
`Only 'Audit' mode can be selected for the second association pairing` until
the old one is deleted. The AzureRM provider records the association as
created even when Azure later fails it, which shows up as the same association
being planned for creation on every run.

The `log-analytics` module includes moved blocks for workspaces and scoped
services previously managed by its nested `workspace` module. Extmon's workspace
addresses remain unchanged. Review each environment's plan before applying to
confirm that existing resources are moved rather than recreated.

The `storageaccount` module includes moved blocks for resources previously
managed by the nested `account` module. Extmon's existing storage resource
addresses remain unchanged, but its perimeter and associations are new.
Review plans before applying, including Extmon's transition to
`SecuredByPerimeter`.
