# 💙 Cisco ACI **Fabric-Wide Settings** Terraform Module

> Manage the Cisco ACI fabric's global settings singleton (class `infraSetPol`, DN `uni/infra/settings`) together with the fabric- and infra-scoped system policies it is typically hardened alongside — COOP, ISIS domain, MCP, Port Tracking, Error Disable Recovery, Power Supply Redundancy, and the endpoint-protection family — as a typed, secure-by-default building block targeting `CiscoDevNet/aci ~> 2.20`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/CiscoDevNet%2Faci-~%3E%202.20-00BCEB?logo=cisco&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-aggregation-8957E5)
![Resources](https://img.shields.io/badge/resources-11-2E7D32)

## 🧩 Overview

This module manages the fabric's baseline operational and security posture as one coherent, secure-by-default unit:

- 🌐 **Fabric-wide settings** (`aci_fabric_wide_settings.this`) — the keystone `infraSetPol` singleton at the fixed DN `uni/infra/settings`, covering subnet/VLAN validation, Opflex transport security, endpoint learning, and first-time bring-up port blacklisting.
- 🛡️ **Eight further fabric singletons, each opt-in via `null`** — Port Tracking, COOP, ISIS domain, MCP instance, Error Disable Recovery, Endpoint Loop Protection, Endpoint IP Aging, and Endpoint Controls. Each is modeled as `for_each` over a 0-or-1 map rather than `count`, so managing it is a deliberate, addressable choice.
- 🔢 **Two genuinely multi-instance resources** — Fabric Node Control and Power Supply Redundancy Policy, each `for_each` over a typed map keyed by name, for fabrics that need more than one named policy.
- 🔑 **A dedicated sensitive input for the one secret in this module** — the MCP shared PDU key (`mcp_instance_policy_key`), kept out of the plannable object entirely because a sensitive value cannot itself gate a `for_each`.
- 🏷️ **The ACI metadata tail** — `annotation` (preserved as `orchestrator:terraform`), `name_alias`, and `description` on every resource that exposes it.
- 🔑 **Scope, not credentials** — every object here is fabric/infra-scoped directly under `uni/infra` or `uni/fabric`; there is no parent DN to take as an input, and authentication/the APIC URL remain the caller's provider concern.

> 💡 **Why it matters:** these are the policies that decide whether the fabric authenticates its own control-plane peers (COOP), trusts its own Opflex clients, validates VLANs and subnets before they're used, and reacts protectively to loops and rogue endpoints. They are also easy to overlook because none of them belong to a tenant — grouping them in one module means a fabric-hardening review touches one file, not eight scattered ad-hoc resources.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support
in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
graph LR
  apic["Cisco APIC fabric (provider auth, out of band)"]:::ext
  fws["terraform-aci-fabric-wide-settings (this module)"]:::this
  infraset["aci_fabric_wide_settings - class infraSetPol - DN uni/infra/settings"]:::keystone
  sibs["aci_port_tracking / aci_coop_policy / aci_isis_domain_policy / aci_mcp_instance_policy / aci_error_disable_recovery / aci_endpoint_loop_protection / aci_endpoint_ip_aging_profile / aci_endpoint_controls (fabric singletons)"]:::keystone
  nc["aci_fabric_node_control (for_each by name)"]:::keystone
  psu["aci_power_supply_redundancy_policy (for_each by name)"]:::keystone
  aaep["terraform-aci-attachable-access-entity-profile"]:::sib
  vlanpool["terraform-aci-vlan-pool"]:::sib
  physdom["terraform-aci-physical-domain"]:::sib
  swpg["terraform-aci-access-switch-policy-group"]:::sib
  mon["terraform-aci-monitoring-policy"]:::sib
  vault["secrets manager (out of band)"]:::ext

  apic -->|"provider configured by caller"| fws
  fws -->|"manages"| infraset
  fws -->|"manages (optional, null-gated)"| sibs
  fws -->|"manages (for_each)"| nc
  fws -->|"manages (for_each)"| psu
  vault -->|"mcp_instance_policy_key (sensitive)"| fws
  nc -->|"fabric_node_control_dns"| swpg
  psu -->|"power_supply_redundancy_policy_dns"| swpg
  aaep -.->|"sibling access-policy module"| fws
  vlanpool -.->|"sibling access-policy module"| fws
  physdom -.->|"sibling access-policy module"| fws
  mon -.->|"sibling fabric-wide module"| fws

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef keystone fill:#0D274D,color:#fff,stroke:#0D274D;
  classDef sib fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef ext fill:#eeeeff,color:#333,stroke:#9999ff;
```

Unlike a tenant-scoped module, this one has no parent DN and no tenant-scoped descendants. It sits alongside the other fabric/access-policy modules (`terraform-aci-attachable-access-entity-profile`, `terraform-aci-vlan-pool`, `terraform-aci-physical-domain`, `terraform-aci-monitoring-policy`) as a peer that hardens the fabric's own control plane rather than a tenant's data plane. Its two named collections — Fabric Node Control and Power Supply Redundancy — emit DN maps that a switch-policy-group module consumes by reference.

## 🧬 What this module builds

```mermaid
graph TD
  fwsv["fabric_wide_settings object"]:::in
  ptv["port_tracking / coop_policy / isis_domain_policy / mcp_instance_policy / error_disable_recovery / endpoint_loop_protection / endpoint_ip_aging_profile / endpoint_controls (each optional, null-gated)"]:::in
  mcpkey["mcp_instance_policy_key (sensitive)"]:::in
  ncv["fabric_node_controls map"]:::in
  psuv["power_supply_redundancy_policies map"]:::in

  this["aci_fabric_wide_settings.this (keystone, infraSetPol)"]:::this
  singles["8 singleton resources (for_each 0-or-1 map each)"]:::this
  ncr["aci_fabric_node_control.this (for_each by name)"]:::this
  psur["aci_power_supply_redundancy_policy.this (for_each by name)"]:::this

  oid["output: id (DN uni/infra/settings)"]:::out
  osingle["outputs: *_dn (one per singleton, null if unmanaged)"]:::out
  onc["output: fabric_node_control_dns (map)"]:::out
  opsu["output: power_supply_redundancy_policy_dns (map)"]:::out

  fwsv --> this
  ptv --> singles
  mcpkey --> singles
  ncv --> ncr
  psuv --> psur

  this --> oid
  singles --> osingle
  ncr --> onc
  psur --> opsu

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef in fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef out fill:#eeeeff,color:#333,stroke:#9999ff;
```

**Resource inventory**

| Resource | Name | Cardinality | Role |
|---|---|---|---|
| `aci_fabric_wide_settings` | `this` | 1 (keystone) | Fabric-global settings singleton (`infraSetPol`). |
| `aci_port_tracking` | `this` | 0..1 (`for_each`, `null`-gated) | Port Tracking singleton (`infraPortTrackPol`). |
| `aci_coop_policy` | `this` | 0..1 (`for_each`, `null`-gated) | COOP authentication-mode singleton (`coopPol`). |
| `aci_isis_domain_policy` | `this` | 0..1 (`for_each`, `null`-gated) | Fabric ISIS domain/level singleton (`isisDomPol`). |
| `aci_mcp_instance_policy` | `this` | 0..1 (`for_each`, `null`-gated) | Miscabling Protocol instance singleton (`mcpInstPol`). |
| `aci_error_disable_recovery` | `this` | 0..1 (`for_each`, `null`-gated) | Error Disable Recovery singleton + `dynamic "edr_event"` rules (`edrErrDisRecoverPol` / `edrEventP`). |
| `aci_endpoint_loop_protection` | `this` | 0..1 (`for_each`, `null`-gated) | Endpoint Loop Protection singleton (`epLoopProtectP`). |
| `aci_endpoint_ip_aging_profile` | `this` | 0..1 (`for_each`, `null`-gated) | Endpoint IP Aging Profile singleton (`epIpAgingP`). |
| `aci_endpoint_controls` | `this` | 0..1 (`for_each`, `null`-gated) | Endpoint Controls / rogue-endpoint detection singleton (`epControlP`). |
| `aci_fabric_node_control` | `this` | 0..N (`for_each` over `fabric_node_controls`) | Named Fabric Node Control policies (`fabricNodeControl`). |
| `aci_power_supply_redundancy_policy` | `this` | 0..N (`for_each` over `power_supply_redundancy_policies`) | Named Power Supply Redundancy policies (`psuInstPol`). |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.3.0` (uses `optional()` object defaults) |
| Provider | `CiscoDevNet/aci ~> 2.20` |
| Provider block | **None in this module** — the caller configures and authenticates the provider (username/password, X.509 signature, or login domain) out of band. |
| Scope | None — every resource is fabric/infra-scoped directly under `uni/infra` or `uni/fabric` (no parent DN). |

**Schema notes that bite** (verified against the live provider schema via an offline enum probe):

- 🔒 **Nine of the eleven resources here are classic (SDKv2) singletons.** The provider's own documentation states a caller "cannot create more than one instance" of `aci_fabric_wide_settings`, `aci_port_tracking`, `aci_coop_policy`, `aci_isis_domain_policy`, `aci_mcp_instance_policy`, `aci_error_disable_recovery`, `aci_endpoint_loop_protection`, `aci_endpoint_ip_aging_profile`, and `aci_endpoint_controls` — Terraform only ever changes the configuration of an object APIC already created.
- ℹ️ **Optional singletons use `for_each` over a 0-or-1 map, never `count`.** Each is gated by `var.<name> != null ? { "this" = var.<name> } : {}` — addressing stays stable and no whole-resource churn happens when a caller flips a singleton in or out.
- ⚠️ **A sensitive value cannot gate a `for_each`.** Terraform rejects it outright ("the sensitive value could be exposed as a resource instance key"). `mcp_instance_policy_key` is therefore its own `sensitive = true` variable, wired directly onto the `key` argument, while the non-secret `mcp_instance_policy` object drives the `for_each`.
- ℹ️ **`edr_event` is a classic repeatable nested block**, not a typed `relation_to_*` attribute — the live schema reports it as `NESTED BLOCK (nesting=list)`. This module renders it with a `dynamic "edr_event"` block over the typed `edr_events` map, keyed by event category.
- ℹ️ **`aci_fabric_node_control` and `aci_power_supply_redundancy_policy` are the two true multi-instance resources.** Both require `name` and are keyed by it via `for_each` over `fabric_node_controls` / `power_supply_redundancy_policies`.
- ⚠️ **Numeric-looking fields are strings in the live schema.** `mtu`, `redistrib_metric`, the LSP/SPF intervals, `delay`, `minlinks`, `init_delay_time`, `loop_detect_mult`, `tx_freq`, `tx_freq_msec`, `hold_intvl`, `rogue_ep_detect_intvl`, `rogue_ep_detect_mult`, `err_dis_recov_intvl`, and `loop_detect_intvl` are all provider-typed `string`; this module surfaces them as Terraform `number` and renders `tostring(...)`, passing `null` (not a stringified default) when unset.
- ⚠️ **Every closed enum was confirmed with a live offline probe**, not guessed from documentation — including the 23-value `edr_events[*].event` category list and the 8-value `power_supply_redundancy_policies[*].administrative_state` list.
- ⚠️ **`restrict_infra_vlan_traffic` and `port_tracking.include_apic_ports` require APIC 5.0+.** Setting either on an older APIC fails at apply, not at plan.

## 🔑 Required APIC Roles & Privileges

Scope the caller's APIC login to the least privilege this module needs:

- **`aci_fabric_wide_settings`, `aci_coop_policy`, `aci_isis_domain_policy`, and the endpoint-protection family:** the `admin` role (or a custom role with **fabric-equipment** / **fabric-infra-policy** write privilege) scoped to the `all` security domain — these are fabric-global objects, not tenant-scoped, so no `tenant-admin` role reaches them.
- **`aci_fabric_node_control` and `aci_power_supply_redundancy_policy`:** the same fabric-infra write privilege; changes affect switch-level telemetry/analytics and power-supply behavior fabric-wide.
- **`aci_mcp_instance_policy`:** the same fabric-infra write privilege, plus whatever access control governs the secrets manager supplying `mcp_instance_policy_key`.

The module never sees a credential — authentication is a provider/caller concern supplied out of band (e.g. `ACI_USERNAME` / `ACI_PASSWORD`, or `ACI_PRIVATE_KEY` / `ACI_CERT_NAME` for signature-based auth).

## Cisco ACI Prerequisites

- A reachable Cisco APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, with the provider configured and authenticated by the caller. In production, set `insecure = false` with proper CA trust — the provider's own default (`insecure = true`) is not a safe steady state.
- The fabric-wide settings, COOP, ISIS domain, MCP instance, Port Tracking, Error Disable Recovery, and endpoint-protection-family singletons already exist in every fabric — this module only ever updates them.
- APIC 5.0 or later if setting `fabric_wide_settings.restrict_infra_vlan_traffic` or `port_tracking.include_apic_ports` to a non-default value.
- If managing `mcp_instance_policy`, a value for `mcp_instance_policy_key` supplied out of band (e.g. from a secrets manager) — never committed to source control or a `.tfvars` file.

## 📁 Module Structure

```
terraform-aci-fabric-wide-settings/
├── providers.tf     # terraform{} + required_providers (aci ~> 2.20); no provider block
├── variables.tf     # fabric_wide_settings + 8 optional singleton objects + mcp key + 2 named for_each maps
├── main.tf          # aci_fabric_wide_settings.this (keystone) + 10 sibling fabric/infra policies
├── outputs.tf       # id (the keystone DN) first, then one *_dn per singleton, then 2 DN maps
├── README.md        # this document
├── SCOPE.md         # cross-module contract (scope, consumes/emits, roles, prerequisites)
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider (authentication is out of band).
provider "aci" {
  # username / password, or private_key + cert_name for signature auth;
  # url = "https://apic.example.com"; set insecure = false in production.
}

module "fabric_wide_settings" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fabric-wide-settings.git?ref=v1.0.0"

  fabric_wide_settings = {
    description = "Fabric-wide settings — managed by the network platform team"
  }
}

output "fabric_wide_settings_dn" {
  value = module.fabric_wide_settings.id
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `fabric_wide_settings` | `object({...})` | caller |
| `port_tracking` / `coop_policy` / `isis_domain_policy` / `mcp_instance_policy` / `error_disable_recovery` / `endpoint_loop_protection` / `endpoint_ip_aging_profile` / `endpoint_controls` | `object({...})` or `null` | caller (each independently opt-in) |
| `mcp_instance_policy_key` | `string` (sensitive) or `null` | caller / secrets manager, out of band |
| `fabric_node_controls` | `map(object({...}))` | caller |
| `power_supply_redundancy_policies` | `map(object({...}))` | caller |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Fabric-wide settings DN (`uni/infra/settings`) — primary reference | audits / documentation |
| `port_tracking_dn` … `endpoint_controls_dn` | DN of each managed singleton, or `null` if unmanaged | audits |
| `fabric_node_control_dns` | Map of key → Fabric Node Control DN | `terraform-aci-access-switch-policy-group` (node-group references) |
| `power_supply_redundancy_policy_dns` | Map of key → Power Supply Redundancy Policy DN | `terraform-aci-access-switch-policy-group` (switch policy group references) |

## 📚 Example Library

<details><summary><strong>1 · Minimal — fabric-wide settings with secure defaults</strong></summary>

```hcl
module "fabric_wide_settings" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fabric-wide-settings.git?ref=v1.0.0"

  fabric_wide_settings = {}
}
```

> 💡 The minimal call manages only the keystone singleton, with every protective check on (subnet check, overlapping-VLAN validation, physical-domain validation, Opflex client-certificate + SSL enforcement, policy-sync port blacklisting) and every permissive/optional behavior off. None of the other ten resources are touched — all default to `null` (unmanaged).
</details>

<details><summary><strong>2 · Naming and description on the keystone</strong></summary>

```hcl
module "fabric_wide_settings" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fabric-wide-settings.git?ref=v1.0.0"

  fabric_wide_settings = {
    name_alias  = "Fabric-Settings"
    description = "Fabric-wide settings — reviewed quarterly by network platform"
  }
}
```

> ℹ️ `name` and `name_alias` are display-only here — the object's DN (`uni/infra/settings`) is fixed regardless of either.
</details>

<details><summary><strong>3 · Relaxing a specific fabric-wide knob (explicit opt-out)</strong></summary>

```hcl
module "fabric_wide_settings" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fabric-wide-settings.git?ref=v1.0.0"

  fabric_wide_settings = {
    enable_remote_leaf_direct = true
  }
}
```

> ⚠️ `enable_remote_leaf_direct = true` allows remote-leaf-to-remote-leaf direct traffic — a deliberate widening from this module's off-by-default posture. Enable it only where the remote-leaf design requires direct east-west traffic between remote-leaf pairs.
</details>

<details><summary><strong>4 · Widening the allowed Opflex SSL protocol set</strong></summary>

```hcl
module "fabric_wide_settings" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fabric-wide-settings.git?ref=v1.0.0"

  fabric_wide_settings = {
    opflexp_ssl_protocols = ["TLSv1.1", "TLSv1.2"]
  }
}
```

> 🔒 The default is `["TLSv1.2"]` only. Add `TLSv1.1` (or `TLSv1`) only to interoperate with legacy Opflex clients that cannot negotiate TLS 1.2 — never as a steady-state choice.
</details>

<details><summary><strong>5 · Port Tracking, enabled with tuned thresholds</strong></summary>

```hcl
module "fabric_wide_settings" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fabric-wide-settings.git?ref=v1.0.0"

  fabric_wide_settings = {}

  port_tracking = {
    enabled  = true
    delay    = 30
    minlinks = 2
  }
}
```

> 💡 `port_tracking` defaults to `null` (unmanaged); this example opts in and brings down access ports fabric-wide if fewer than 2 spine-facing uplinks remain active for 30 seconds.
</details>

<details><summary><strong>6 · COOP in compatible mode (explicit opt-out)</strong></summary>

```hcl
module "fabric_wide_settings" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fabric-wide-settings.git?ref=v1.0.0"

  fabric_wide_settings = {}

  coop_policy = {
    type = "compatible"
  }
}
```

> ⚠️ The default `type` is `strict` (authenticated COOP peers only). `compatible` accepts unauthenticated COOP messages too — use it only during a mixed-hardware migration window, and revert to `strict` once complete.
</details>

<details><summary><strong>7 · Fabric ISIS domain tuning</strong></summary>

```hcl
module "fabric_wide_settings" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fabric-wide-settings.git?ref=v1.0.0"

  fabric_wide_settings = {}

  isis_domain_policy = {
    mtu              = 1500
    redistrib_metric = 32
  }
}
```

> ℹ️ Fields left `null` (the LSP/SPF timers, `isis_level_type`) keep the provider's own defaults — set them only when a specific convergence-tuning need exists.
</details>

<details><summary><strong>8 · MCP instance policy with the shared key supplied out of band</strong></summary>

```hcl
module "fabric_wide_settings" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fabric-wide-settings.git?ref=v1.0.0"

  fabric_wide_settings = {}

  mcp_instance_policy = {
    loop_protect_act = "port-disable"
  }
  mcp_instance_policy_key = var.mcp_shared_key # from a secrets manager, never a literal
}
```

> 🔒 `mcp_instance_policy_key` is `sensitive = true` and deliberately a separate variable — never inline it as a literal string; source it from your secrets manager (e.g. Vault, AWS Secrets Manager) into a root-module variable.
</details>

<details><summary><strong>9 · Error Disable Recovery for MCP loop and BPDU-guard events</strong></summary>

```hcl
module "fabric_wide_settings" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fabric-wide-settings.git?ref=v1.0.0"

  fabric_wide_settings = {}

  error_disable_recovery = {
    err_dis_recov_intvl = 300
    edr_events = {
      "event-mcp-loop"  = { event = "event-mcp-loop", recover = true }
      "event-bpduguard" = { event = "event-bpduguard" } # recover stays false — manual intervention required
    }
  }
}
```

> 💡 `edr_events` is a map keyed by event category — a stable natural key, mirroring how `terraform-aci-bridge-domain` keys `subnets` by CIDR. `recover` defaults to `false`: an operator confirms before APIC auto-clears the err-disabled state, unless explicitly enabled per event as shown for `event-mcp-loop`.
</details>

<details><summary><strong>10 · Endpoint Loop Protection with the BD-learn-disable action</strong></summary>

```hcl
module "fabric_wide_settings" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fabric-wide-settings.git?ref=v1.0.0"

  fabric_wide_settings = {}

  endpoint_loop_protection = {
    action = ["bd-learn-disable"]
  }
}
```

> ⚠️ The default `action` is `["port-disable"]` — the more disruptive but more certain remediation. `bd-learn-disable` only stops endpoint learning on the affected bridge domain, leaving the port itself up; choose it deliberately where shutting down the port is operationally worse than a learning outage.
</details>

<details><summary><strong>11 · Endpoint IP Aging and Endpoint Controls together</strong></summary>

```hcl
module "fabric_wide_settings" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fabric-wide-settings.git?ref=v1.0.0"

  fabric_wide_settings = {}

  endpoint_ip_aging_profile = { enabled = true }
  endpoint_controls = {
    hold_intvl             = 300
    rogue_ep_detect_intvl  = 60
    rogue_ep_detect_mult   = 4
  }
}
```

> ℹ️ These two singletons are independent: `endpoint_ip_aging_profile` ages out stale learned IPs, while `endpoint_controls` tunes rogue-endpoint detection cadence — enable either, both, or neither.
</details>

<details><summary><strong>12 · A single named Fabric Node Control policy</strong></summary>

```hcl
module "fabric_wide_settings" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fabric-wide-settings.git?ref=v1.0.0"

  fabric_wide_settings = {}

  fabric_node_controls = {
    "leaf-telemetry" = { feature_sel = "telemetry" }
  }
}
```

> 💡 `fabric_node_controls` is keyed by name — the natural key that also becomes the object's `name` attribute. Unlike the singletons above, this resource supports multiple named instances.
</details>

<details><summary><strong>13 · Multiple named Power Supply Redundancy policies</strong></summary>

```hcl
module "fabric_wide_settings" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fabric-wide-settings.git?ref=v1.0.0"

  fabric_wide_settings = {}

  power_supply_redundancy_policies = {
    "spine-psu-redundant" = { administrative_state = "rdn" }
    "leaf-psu-nonredun"   = { administrative_state = "n-rdn" }
  }
}
```

> ℹ️ Each map entry becomes its own `aci_power_supply_redundancy_policy` under `for_each` — order-independent, and safe to add or remove entries without disturbing the others. Reference these by name from a switch policy group.
</details>

<details><summary><strong>14 · A fully-hardened fabric-wide posture</strong></summary>

```hcl
module "fabric_wide_settings" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fabric-wide-settings.git?ref=v1.0.0"

  fabric_wide_settings = {
    description = "Hardened fabric-wide posture — network platform team"
  }

  port_tracking             = { enabled = true, delay = 30, minlinks = 2 }
  coop_policy                = { type = "strict" }
  isis_domain_policy          = { mtu = 1500 }
  mcp_instance_policy        = { loop_protect_act = "port-disable" }
  mcp_instance_policy_key     = var.mcp_shared_key
  error_disable_recovery      = {
    err_dis_recov_intvl = 300
    edr_events           = { "event-mcp-loop" = { event = "event-mcp-loop", recover = true } }
  }
  endpoint_loop_protection    = { action = ["port-disable"] }
  endpoint_ip_aging_profile   = { enabled = true }
  endpoint_controls           = { rogue_ep_detect_mult = 4 }

  fabric_node_controls = {
    "leaf-telemetry" = { feature_sel = "telemetry" }
  }
  power_supply_redundancy_policies = {
    "spine-psu-redundant" = { administrative_state = "rdn" }
  }
}
```

> 🔒 A representative "everything on" configuration for a fabric hardening pass — every singleton opted in, both named collections populated. Most fabrics manage a smaller subset; this shows what a fully-populated call looks like.
</details>

<details><summary><strong>15 · 🏗️ End-to-end composition — fabric-wide hardening alongside a tenant policy tree</strong></summary>

```hcl
provider "aci" {
  # configured + authenticated by the caller; insecure = false in production
}

# 1) Fabric-wide hardening — independent of any tenant, applied once per fabric.
module "fabric_wide_settings" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-fabric-wide-settings.git?ref=v1.0.0"

  fabric_wide_settings = {
    description = "Fabric-wide settings — network platform team"
  }
  coop_policy              = { type = "strict" }
  endpoint_loop_protection = { action = ["port-disable"] }

  power_supply_redundancy_policies = {
    "spine-psu-redundant" = { administrative_state = "rdn" }
  }
}

# 2) A tenant and its policy tree — entirely independent of the fabric-wide module.
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  tenant = { name = "core-prod", description = "Core production tenant" }
}

module "vrf" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-vrf.git?ref=v1.0.0"
  tenant_dn = module.tenant.id
  vrf       = { name = "core-vrf" }
}

module "bridge_domain" {
  source        = "git::https://github.com/microsoftexpert/terraform-aci-bridge-domain.git?ref=v1.0.0"
  tenant_dn     = module.tenant.id
  bridge_domain = { name = "app-bd", relation_to_vrf = { vrf_name = module.vrf.name } }
  subnets       = { "10.0.1.1/24" = { ip = "10.0.1.1/24" } }
}

output "fabric_wide_settings_dn" { value = module.fabric_wide_settings.id }
output "bridge_domain_dn"        { value = module.bridge_domain.id }
```

> 🏗️ This module hardens the fabric's own control plane once, fabric-wide — it has no relationship to the tenant, VRF, and bridge domain built alongside it, and neither depends on the other's outputs. Both are typically applied in the same pipeline: fabric-wide policy as a one-time (or periodically reviewed) baseline, tenant policy as ongoing day-2 change.
</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:--:|---|---|
| `fabric_wide_settings` | `object({...})` | ✅ | — | The keystone fabric-wide settings singleton. |
| `port_tracking` | `object({...})` | ➖ | `null` | Port Tracking singleton; `null` leaves it unmanaged. |
| `coop_policy` | `object({...})` | ➖ | `null` | COOP policy singleton; `null` leaves it unmanaged. |
| `isis_domain_policy` | `object({...})` | ➖ | `null` | Fabric ISIS domain/level singleton; `null` leaves it unmanaged. |
| `mcp_instance_policy` | `object({...})` | ➖ | `null` | MCP instance singleton (excludes the key); `null` leaves it unmanaged. |
| `mcp_instance_policy_key` | `string` (sensitive) | ➖ | `null` | The shared MCP PDU key; required only when `mcp_instance_policy` is set. |
| `error_disable_recovery` | `object({...})` | ➖ | `null` | Error Disable Recovery singleton + `edr_events` map; `null` leaves it unmanaged. |
| `endpoint_loop_protection` | `object({...})` | ➖ | `null` | Endpoint Loop Protection singleton; `null` leaves it unmanaged. |
| `endpoint_ip_aging_profile` | `object({...})` | ➖ | `null` | Endpoint IP Aging Profile singleton; `null` leaves it unmanaged. |
| `endpoint_controls` | `object({...})` | ➖ | `null` | Endpoint Controls singleton; `null` leaves it unmanaged. |
| `fabric_node_controls` | `map(object({...}))` | ➖ | `{}` | Named Fabric Node Control policies, keyed by name. |
| `power_supply_redundancy_policies` | `map(object({...}))` | ➖ | `{}` | Named Power Supply Redundancy policies, keyed by name. |

<details><summary><strong>Full input schema (from <code>variables.tf</code>)</strong></summary>

```hcl
variable "fabric_wide_settings" {
  type = object({
    name        = optional(string, null)
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)

    disable_ep_dampening              = optional(bool, false)
    domain_validation                  = optional(bool, true)
    enable_mo_streaming                = optional(bool, false)
    enable_remote_leaf_direct          = optional(bool, false)
    enforce_subnet_check              = optional(bool, true)
    leaf_opflexp_authenticate_clients = optional(bool, true)
    leaf_opflexp_use_ssl              = optional(bool, true)
    opflexp_authenticate_clients      = optional(bool, true)
    opflexp_ssl_protocols              = optional(list(string), ["TLSv1.2"]) # subset of TLSv1 | TLSv1.1 | TLSv1.2
    opflexp_use_ssl                    = optional(bool, true)
    policy_sync_node_bringup          = optional(bool, true)
    reallocate_gipo                    = optional(bool, false)
    restrict_infra_vlan_traffic       = optional(bool, true)
    unicast_xr_ep_learn_disable       = optional(bool, false)
    validate_overlapping_vlans         = optional(bool, true)
  })
}

variable "port_tracking" {
  type = object({
    enabled            = optional(bool, false)      # admin_st on/off
    include_apic_ports = optional(bool, false)       # APIC 5.0+
    delay              = optional(number, null)      # seconds, 1-300
    minlinks           = optional(number, null)      # 0-48
    annotation         = optional(string, "orchestrator:terraform")
    name_alias         = optional(string, null)
    description        = optional(string, null)
  })
  default = null
}

variable "coop_policy" {
  type = object({
    type        = optional(string, "strict")  # compatible | strict
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
  })
  default = null
}

variable "isis_domain_policy" {
  type = object({
    mtu                 = optional(number, null)  # 256-4352
    redistrib_metric    = optional(number, null)  # 1-63
    lsp_fast_flood      = optional(bool, true)     # enabled | disabled
    lsp_gen_init_intvl  = optional(number, null)  # ms, 50-120000
    lsp_gen_max_intvl   = optional(number, null)  # ms, 50-120000
    lsp_gen_sec_intvl   = optional(number, null)  # ms, 50-120000
    spf_comp_init_intvl = optional(number, null)  # ms, 50-120000
    spf_comp_max_intvl  = optional(number, null)  # ms, 50-120000
    spf_comp_sec_intvl  = optional(number, null)  # ms, 50-120000
    isis_level_name     = optional(string, null)
    isis_level_type     = optional(string, "l1")   # l1 | l2
    annotation          = optional(string, "orchestrator:terraform")
    name_alias          = optional(string, null)
    description         = optional(string, null)
  })
  default = null
}

variable "mcp_instance_policy" {
  type = object({
    enabled          = optional(bool, true)                # admin_st enabled | disabled
    ctrl             = optional(list(string), [])           # subset of pdu-per-vlan | stateful-ha
    loop_protect_act = optional(string, "port-disable")    # port-disable | none
    init_delay_time  = optional(number, null)               # seconds, 0-1800
    loop_detect_mult = optional(number, null)               # 1-255
    tx_freq          = optional(number, null)               # seconds, 0-300
    tx_freq_msec     = optional(number, null)               # ms, 0-999
    annotation       = optional(string, "orchestrator:terraform")
    name_alias       = optional(string, null)
    description      = optional(string, null)
  })
  default = null
}

variable "mcp_instance_policy_key" {
  type      = string
  default   = null
  sensitive = true
}

variable "error_disable_recovery" {
  type = object({
    err_dis_recov_intvl = optional(number, null)   # seconds, 30-65535
    annotation          = optional(string, "orchestrator:terraform")
    name_alias           = optional(string, null)
    description          = optional(string, null)
    edr_events = optional(map(object({              # keyed by event category
      event       = string                           # one of 23 documented ACI event categories
      recover     = optional(bool, false)
      annotation  = optional(string, "orchestrator:terraform")
      name_alias  = optional(string, null)
      description = optional(string, null)
    })), {})
  })
  default = null
}

variable "endpoint_loop_protection" {
  type = object({
    enabled           = optional(bool, true)
    action             = optional(list(string), ["port-disable"]) # subset of bd-learn-disable | port-disable
    loop_detect_intvl = optional(number, null)                    # seconds, 30-300
    loop_detect_mult  = optional(number, null)                    # 1-255
    annotation        = optional(string, "orchestrator:terraform")
    name_alias        = optional(string, null)
    description       = optional(string, null)
  })
  default = null
}

variable "endpoint_ip_aging_profile" {
  type = object({
    enabled     = optional(bool, true)
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
  })
  default = null
}

variable "endpoint_controls" {
  type = object({
    enabled               = optional(bool, true)
    hold_intvl             = optional(number, null) # seconds, 300-3600
    rogue_ep_detect_intvl = optional(number, null) # seconds, 30-3600
    rogue_ep_detect_mult  = optional(number, null) # 2-65535
    annotation             = optional(string, "orchestrator:terraform")
    name_alias              = optional(string, null)
    description             = optional(string, null)
  })
  default = null
}

variable "fabric_node_controls" {
  type = map(object({
    control     = optional(string, "None")        # Dom | None
    feature_sel = optional(string, "telemetry")   # analytics | netflow | telemetry
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
  }))
  default = {}
}

variable "power_supply_redundancy_policies" {
  type = map(object({
    administrative_state = optional(string, "comb") # comb|insrc-rdn|n-rdn|not-supp|ps-rdn|rdn|sinin-rdn|unknown
    annotation            = optional(string, "orchestrator:terraform")
    name_alias             = optional(string, null)
    description            = optional(string, null)
  }))
  default = {}
}
```

</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | Fabric-wide settings DN (`uni/infra/settings`) | Primary cross-module reference. |
| `port_tracking_dn` | Port Tracking DN | `null` when `var.port_tracking` is `null`. |
| `coop_policy_dn` | COOP policy DN | `null` when `var.coop_policy` is `null`. |
| `isis_domain_policy_dn` | ISIS domain policy DN | `null` when `var.isis_domain_policy` is `null`. |
| `mcp_instance_policy_dn` | MCP instance policy DN | `null` when `var.mcp_instance_policy` is `null`. |
| `error_disable_recovery_dn` | Error Disable Recovery DN | `null` when `var.error_disable_recovery` is `null`. |
| `endpoint_loop_protection_dn` | Endpoint Loop Protection DN | `null` when `var.endpoint_loop_protection` is `null`. |
| `endpoint_ip_aging_profile_dn` | Endpoint IP Aging Profile DN | `null` when `var.endpoint_ip_aging_profile` is `null`. |
| `endpoint_controls_dn` | Endpoint Controls DN | `null` when `var.endpoint_controls` is `null`. |
| `fabric_node_control_dns` | Map of key → Fabric Node Control DN | For downstream reference (e.g. switch policy groups). |
| `power_supply_redundancy_policy_dns` | Map of key → Power Supply Redundancy Policy DN | For downstream reference (e.g. switch policy groups). |

## 🧠 Architecture Notes

- **One keystone, ten fabric/infra siblings, no nesting.** `aci_fabric_wide_settings.this` is the keystone; the other ten resources are grouped here for change-management coherence — none nests under the keystone's DN or under each other, since every one of them is an independent fabric- or infra-scoped policy.
- **`for_each` over 0-or-1, never `count`, for optional singletons.** Each optional singleton (Port Tracking, COOP, ISIS domain, MCP, Error Disable Recovery, Endpoint Loop Protection, Endpoint IP Aging, Endpoint Controls) is gated by `var.x != null ? { "this" = var.x } : {}` — this satisfies the suite's never-`count` rule while making management of a system object an explicit, addressable opt-in.
- **The sensitive MCP key lives outside the `for_each`-gating object.** Terraform refuses a sensitive value as a `for_each` key or map value; `mcp_instance_policy_key` is a standalone `sensitive = true` variable wired directly onto the `key` argument, while the non-secret `mcp_instance_policy` object alone drives `for_each` and every other attribute.
- **`edr_event` is a `dynamic` block, not a typed relation.** The live schema reports it as a classic repeatable nested block; this module renders it with `dynamic "edr_event"` over the typed `edr_events` map, keyed by event category, so adding or removing one event's recovery rule never disturbs another's.
- **String-typed numerics, rendered defensively.** Every numeric-looking field in the live schema is actually a `string`; this module accepts Terraform `number` and renders `tostring(...)` only when non-null, so an unset field passes through as `null` and inherits the provider's own default rather than a guessed literal.
- **Stable `for_each` keys on the two true collections.** `fabric_node_controls` and `power_supply_redundancy_policies` are keyed by name — the same value assigned to each resource's `name` attribute — so inserting or removing one named policy never disturbs another's address in state.
- **Secure by default, resource by resource.** The keystone's protective checks default on and its permissive behaviors default off; every other singleton defaults to its most protective posture (COOP `strict`, MCP `port-disable`, endpoint loop protection and rogue-endpoint detection enabled) but is left entirely unmanaged (`null`) unless the caller opts in — this module never silently reconfigures a fabric singleton the caller didn't ask about.

## 🧱 Design Principles

| Concern | Secure default | How to opt out (deliberately) |
|---|---|---|
| `fabric_wide_settings.enforce_subnet_check` / `validate_overlapping_vlans` / `domain_validation` | `true` — protective checks on | Set `false` only if a specific migration scenario requires it. |
| `fabric_wide_settings.opflexp_*` (client-cert + SSL enforcement) | `true` — Opflex clients authenticate and use TLS | Set `false` only to interoperate with legacy Opflex clients that cannot comply. |
| `fabric_wide_settings.opflexp_ssl_protocols` | `["TLSv1.2"]` — strongest protocol only | Add `TLSv1.1` / `TLSv1` explicitly for legacy interoperability. |
| `fabric_wide_settings.enable_remote_leaf_direct` / `enable_mo_streaming` / `reallocate_gipo` | `false` — narrower default footprint | Enable explicitly where the fabric design calls for it. |
| `port_tracking` / `coop_policy` / … / `endpoint_controls` (all 8 singletons) | `null` — unmanaged unless the caller opts in | Supply the object explicitly to bring it under Terraform management. |
| `coop_policy.type` | `strict` — authenticated COOP peers only | Set `compatible` only for a temporary mixed-hardware migration window. |
| `mcp_instance_policy.loop_protect_act` | `port-disable` — the more protective remediation | Set `none` only where port shutdown on loop detection is unacceptable. |
| `error_disable_recovery.edr_events[*].recover` | `false` — manual confirmation required before re-enabling a port | Set `true` per event where automatic recovery is acceptable. |
| `endpoint_loop_protection.action` | `["port-disable"]` — the more certain remediation | Set `["bd-learn-disable"]` where shutting down the port is operationally worse. |
| `mcp_instance_policy_key` | Not accepted as a literal default; `sensitive = true` | Supply it from a secrets manager, never inline. |
| Transport (provider) | This suite instructs callers to set `insecure = false` with CA trust | The provider default is `insecure = true`; do not keep it as a steady state. |

## 🚀 Runbook

```bash
# From the module directory (offline, no credentials, no backend):
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag: `?ref=v1.0.0` — never a branch.
- This module is plan-only from the library's perspective. A human runs `terraform plan` / `apply` against a sub-production APIC from their own pipeline, with a login scoped to the permissions above. No cloud apply happens here.

## 🧪 Testing

The offline proof gate for this module:

- ✅ `terraform validate` — parses the module, resolves all twelve object/map types, runs every enum/range validation (all values confirmed with a live offline probe), and confirms every argument exists in the provider schema.
- ✅ `terraform fmt -check` — canonical formatting.
- ⛔ **Not exercised offline** (only a real `plan` / `apply` against an APIC covers these): the APIC-side singleton-modification semantics (these objects are never actually created/destroyed), the `mcp_instance_policy_key` required-argument check when `mcp_instance_policy` is set but the key is left `null`, APIC-version gating on `restrict_infra_vlan_traffic` / `include_apic_ports`, and the computed DNs returned as outputs.

## 💬 Example Output

```text
$ terraform output
id                                  = "uni/infra/settings"
port_tracking_dn                    = "uni/infra/trackEqptFabP-default"
coop_policy_dn                      = "uni/fabric/pol-default"
isis_domain_policy_dn                = null
mcp_instance_policy_dn               = null
error_disable_recovery_dn           = null
endpoint_loop_protection_dn          = "uni/infra/epLoopProtectP-default"
endpoint_ip_aging_profile_dn         = null
endpoint_controls_dn                = null
fabric_node_control_dns              = {
  "leaf-telemetry" = "uni/fabric/nodecontrol-leaf-telemetry"
}
power_supply_redundancy_policy_dns  = {
  "spine-psu-redundant" = "uni/fabric/psuInstP-spine-psu-redundant"
}
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `fabric_wide_settings.opflexp_ssl_protocols entries must be a subset of: TLSv1, TLSv1.1, TLSv1.2` | An unsupported protocol string was supplied | Use only the documented values. |
| `port_tracking.delay must be between 1 and 300 seconds` (or a similar range error) | A range-typed field is outside its documented bounds | Use a value within the stated range, or leave it `null` to inherit the provider default. |
| `Every fabric_node_controls key must be 1-64 characters and match ^[a-zA-Z0-9_.:-]+$` | A map key used as the object `name` violates ACI naming rules | Rename the map key to a valid ACI object name. |
| Apply fails with a required-argument error on `aci_mcp_instance_policy` | `mcp_instance_policy` is set but `mcp_instance_policy_key` is still `null` | Supply `mcp_instance_policy_key` (from a secrets manager) whenever `mcp_instance_policy` is non-null. |
| Setting `restrict_infra_vlan_traffic` or `port_tracking.include_apic_ports` fails at apply | The target APIC is older than version 5.0 | Upgrade the APIC, or leave the field at its default. |
| A singleton resource shows no planned change even after editing its variable | The corresponding top-level variable is still `null` | Supply the object (even `{}`) to bring that singleton under management. |
| `Post ... 401` / authentication error | Provider not configured or wrong credentials | Configure the `aci` provider with valid credentials and `url`; prefer signature auth for automation. |

## 🔗 Related Docs

- Cisco ACI provider — [`aci_fabric_wide_settings`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/fabric_wide_settings)
- Cisco ACI provider — [`aci_fabric_node_control`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/fabric_node_control), [`aci_port_tracking`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/port_tracking), [`aci_coop_policy`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/coop_policy), [`aci_isis_domain_policy`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/isis_domain_policy), [`aci_mcp_instance_policy`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/mcp_instance_policy), [`aci_error_disable_recovery`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/error_disable_recovery), [`aci_power_supply_redundancy_policy`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/psuinstpol), [`aci_endpoint_loop_protection`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/endpoint_loop_protection), [`aci_endpoint_ip_aging_profile`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/endpoint_ip_aging_profile), [`aci_endpoint_controls`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/endpoint_controls)
- Cisco APIC object model — classes `infraSetPol`, `fabricNodeControl`, `infraPortTrackPol`, `coopPol`, `isisDomPol`, `mcpInstPol`, `edrErrDisRecoverPol`/`edrEventP`, `psuInstPol`, `epLoopProtectP`, `epIpAgingP`, `epControlP`.
- Sibling modules: `terraform-aci-attachable-access-entity-profile`, `terraform-aci-vlan-pool`, `terraform-aci-physical-domain`, `terraform-aci-monitoring-policy`, `terraform-aci-access-switch-policy-group`.
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
