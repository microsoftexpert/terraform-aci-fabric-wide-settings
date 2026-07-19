# SCOPE.md — terraform-aci-fabric-wide-settings

## Design intent

This module manages a coherent group of Cisco ACI **fabric-wide and infrastructure system-settings
policies** as one auditable unit. The keystone, `aci_fabric_wide_settings` (class `infraSetPol`, DN
`uni/infra/settings`), is the fabric's single global settings object; APIC creates it automatically, so the
module only ever changes its configuration. The remaining resources — COOP, ISIS domain, MCP, Port
Tracking, Error Disable Recovery, Power Supply Redundancy, and the endpoint-protection family — are, like
the keystone, fabric- or infra-scoped system policies that live directly under `uni/infra` or `uni/fabric`.
None of them nest under the keystone's DN or under each other; they are grouped here because together they
form the fabric's baseline operational and security posture, are typically reviewed and changed together
during a fabric-hardening pass, and each one is too small to justify its own module. Everything a tenant,
application, or contract composes under (VRFs, bridge domains, EPGs, contracts) is owned by its own module
elsewhere and has no relationship to this one.

## In scope

- `aci_fabric_wide_settings.this` — the keystone fabric-wide settings singleton.
- `aci_port_tracking.this` — Port Tracking singleton (`for_each` over a 0-or-1 map, gated by `null`).
- `aci_coop_policy.this` — COOP authentication-mode singleton (same 0-or-1 pattern).
- `aci_isis_domain_policy.this` — fabric ISIS domain/level singleton (same pattern).
- `aci_mcp_instance_policy.this` — Miscabling Protocol instance singleton (same pattern; the shared key is a
  dedicated sensitive variable).
- `aci_error_disable_recovery.this` — Error Disable Recovery singleton, with a `dynamic "edr_event"` block
  driven by a typed `edr_events` map keyed by event category.
- `aci_endpoint_loop_protection.this` — Endpoint Loop Protection singleton (same 0-or-1 pattern).
- `aci_endpoint_ip_aging_profile.this` — Endpoint IP Aging Profile singleton (same pattern).
- `aci_endpoint_controls.this` — Endpoint Controls (rogue-endpoint / IP-conflict detection) singleton (same
  pattern).
- `aci_fabric_node_control.this` — Fabric Node Control policies, `for_each` over a typed map keyed by name
  (not a singleton — multiple named policies can exist).
- `aci_power_supply_redundancy_policy.this` — Power Supply Redundancy policies, `for_each` over a typed map
  keyed by name (not a singleton).

## Out of scope / consumed by DN

- Everything tenant-scoped (tenants, VRFs, bridge domains, application profiles, EPGs, contracts, filters)
  — owned by its own module and entirely unrelated to this module's fabric-global policies.
- Fabric node-group profiles and switch policy groups that *reference* `aci_fabric_node_control` /
  `aci_power_supply_redundancy_policy` by name — owned by their own (access-policy) modules and consumed by
  reference, not created here.
- Any secrets manager or vault supplying `mcp_instance_policy_key` — provisioned out of band, never read or
  written by this module.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `fabric_wide_settings` | `object({...})` | caller |
| `port_tracking` | `object({...})` or `null` | caller |
| `coop_policy` | `object({...})` or `null` | caller |
| `isis_domain_policy` | `object({...})` or `null` | caller |
| `mcp_instance_policy` | `object({...})` or `null` | caller |
| `mcp_instance_policy_key` | `string` (sensitive) or `null` | caller / secrets manager, out of band |
| `error_disable_recovery` | `object({...})` or `null` | caller |
| `endpoint_loop_protection` | `object({...})` or `null` | caller |
| `endpoint_ip_aging_profile` | `object({...})` or `null` | caller |
| `endpoint_controls` | `object({...})` or `null` | caller |
| `fabric_node_controls` | `map(object({...}))` | caller |
| `power_supply_redundancy_policies` | `map(object({...}))` | caller |

This module is fabric-scoped — it takes **no** parent DN and no provider configuration (credentials/URL are
the caller's concern).

## 🔑 Required APIC Roles & Privileges

- **`fabric-wide-settings`, `coop`, `isis`, and the endpoint-protection family:** the `admin` role (or a
  custom role with **fabric-equipment** / **fabric-infra-policy** write privilege) scoped to the `all`
  security domain — these are fabric-global objects, not tenant-scoped, so no `tenant-admin` role can manage
  them.
- **`aci_fabric_node_control` and `aci_power_supply_redundancy_policy`:** the same fabric-infra write
  privilege; changes here affect switch monitoring/telemetry and power-supply behavior fabric-wide.
- **`aci_mcp_instance_policy`:** the same fabric-infra write privilege, plus whatever access control governs
  the secrets manager supplying `mcp_instance_policy_key`.

## Cisco ACI Prerequisites

- A reachable APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, configured and
  authenticated by the caller (never in this module); in production, `insecure = false` with proper CA
  trust.
- The fabric-wide settings, COOP, ISIS domain, MCP instance, Port Tracking, Error Disable Recovery, and
  endpoint-protection-family singletons already exist in every fabric (APIC creates them automatically) —
  this module only ever updates them, never creates or destroys them.
- APIC version 5.0 or later if setting `fabric_wide_settings.restrict_infra_vlan_traffic` or
  `port_tracking.include_apic_ports` to a non-default value (both are version-gated per the live provider
  schema).
- If managing `mcp_instance_policy`, a value for `mcp_instance_policy_key` supplied out of band (e.g. from a
  secrets manager), not committed to source control.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | Fabric-wide settings DN (`uni/infra/settings`) | audits / documentation |
| `port_tracking_dn` | Port Tracking DN, or `null` if unmanaged | audits |
| `coop_policy_dn` | COOP policy DN, or `null` if unmanaged | audits |
| `isis_domain_policy_dn` | ISIS domain policy DN, or `null` if unmanaged | audits |
| `mcp_instance_policy_dn` | MCP instance policy DN, or `null` if unmanaged | audits |
| `error_disable_recovery_dn` | Error Disable Recovery DN, or `null` if unmanaged | audits |
| `endpoint_loop_protection_dn` | Endpoint Loop Protection DN, or `null` if unmanaged | audits |
| `endpoint_ip_aging_profile_dn` | Endpoint IP Aging Profile DN, or `null` if unmanaged | audits |
| `endpoint_controls_dn` | Endpoint Controls DN, or `null` if unmanaged | audits |
| `fabric_node_control_dns` | Map of key → Fabric Node Control DN | access-policy modules (node-group profile references) |
| `power_supply_redundancy_policy_dns` | Map of key → Power Supply Redundancy Policy DN | access-policy modules (switch policy group references) |

## Provider gotchas

- Every singleton resource in this module (`aci_fabric_wide_settings`, `aci_port_tracking`,
  `aci_coop_policy`, `aci_isis_domain_policy`, `aci_mcp_instance_policy`, `aci_error_disable_recovery`,
  `aci_endpoint_loop_protection`, `aci_endpoint_ip_aging_profile`, `aci_endpoint_controls`) is a classic
  (SDKv2) resource that modifies a pre-existing fabric object rather than creating/destroying one — the
  provider's own documentation states a caller "cannot create more than one instance" of each.
- Optional singletons are modeled as `for_each` over a 0-or-1 map (`{}` or `{ "this" = var.x }`), never
  `count` — this keeps addressing stable and lets the caller opt a singleton in or out via `null` without
  violating this suite's no-`count` convention.
- A sensitive value cannot gate a `for_each` (Terraform rejects it — the key could leak through the
  resulting instance index). `mcp_instance_policy_key` is therefore a separate, non-object `sensitive =
  true` variable; the non-secret `mcp_instance_policy` object alone drives the `for_each`.
- `aci_error_disable_recovery`'s `edr_event` is a classic repeatable **nested block** (`nesting=list` in the
  live schema), not a typed `relation_to_*` attribute — it is rendered with a `dynamic "edr_event"` block
  over the typed `edr_events` map, keyed by event category.
- `aci_fabric_node_control` and `aci_power_supply_redundancy_policy` are the two genuinely multi-instance
  resources here — both require `name` and are keyed by it via `for_each`, matching this suite's
  never-`count` convention.
- Numeric-looking fields (`mtu`, `redistrib_metric`, the LSP/SPF intervals, `delay`, `minlinks`,
  `init_delay_time`, `loop_detect_mult`, `tx_freq`, `tx_freq_msec`, `hold_intvl`, `rogue_ep_detect_intvl`,
  `rogue_ep_detect_mult`, `err_dis_recov_intvl`, `loop_detect_intvl`) are all typed as **strings** in the
  live provider schema; this module surfaces them as Terraform `number` and renders `tostring(...)`, passing
  `null` (not a stringified default) when the caller leaves them unset so the provider's own default
  applies.
- `restrict_infra_vlan_traffic` (fabric-wide settings) and `include_apic_ports` (Port Tracking) are
  documented as requiring APIC 5.0 or later — setting either on an older APIC fails at apply, not at plan.

## Design decisions

- Per this module suite's aggregation convention, the keystone is `aci_fabric_wide_settings.this` and every
  other resource here is a fabric/infra-scoped sibling grouped for change-management coherence, not a child
  nested under the keystone's DN.
- Per this suite's never-`count` convention, every optional singleton uses the `for_each`-over-a-0-or-1-map
  idiom rather than `count`, and the two genuinely multi-instance resources use `for_each` over a typed map
  keyed by name.
- Per this suite's secure-by-default convention, the minimal `fabric_wide_settings` call turns on every
  protective check the object exposes (subnet check, overlapping-VLAN validation, physical-domain
  validation, Opflex client-certificate and SSL enforcement, policy-sync port blacklisting) and leaves every
  permissive/optional behavior (MO streaming, remote-leaf-direct traffic, GIPo reallocation, disabling
  endpoint dampening or XR endpoint learning) off; every other singleton defaults to its most protective
  posture (COOP `strict`, MCP loop-protection `port-disable`, endpoint loop protection and rogue-endpoint
  detection enabled) and is left entirely unmanaged (`null`) unless the caller opts in.
- Per this suite's secrets convention, the MCP shared key is a dedicated `sensitive = true` variable,
  provisioned out of band — never a plaintext default and never combined into a `for_each`-gating object.
- Per this suite's type-is-the-contract convention, every closed enum here (`disable_ep_dampening`-style
  yes/no fields, `control`, `feature_sel`, `type`, `isis_level_type`, `loop_protect_act`, `ctrl`, `action`,
  `administrative_state`, `edr_events[*].event`) is validated at plan time against the exact values
  confirmed live against the provider's own schema validators, and every ACI naming-rule key (the map keys
  of `fabric_node_controls` and `power_supply_redundancy_policies`) is length/charset validated.
