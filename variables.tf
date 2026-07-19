# This module takes no parent DN. Every object it manages is a fabric- or
# infra-scoped system policy that lives directly under uni/infra or uni/fabric —
# there is no tenant, application-profile, or other MIT parent to compose under.

variable "fabric_wide_settings" {
  description = <<-EOT
    The fabric-wide settings policy to manage (resource aci_fabric_wide_settings,
    class infraSetPol, DN uni/infra/settings).

    This is the single, fabric-global infraSetPol singleton — APIC creates it
    automatically and this module only ever changes its configuration; it is
    never created or destroyed. The minimal call (`{}`) leaves every knob at this
    module's secure default: protective checks (subnet check, overlapping-VLAN
    validation, physical-domain validation, Opflex client-certificate + SSL
    enforcement, policy-sync port blacklisting) ON, and permissive/optional
    behaviors (MO streaming, remote-leaf-direct, GIPo reallocation, disabling
    endpoint dampening or XR endpoint learning) OFF.

    object({
      name        = optional(string, null)                     # Descriptive name; not part of the DN (the object is a fabric singleton).
      annotation  = optional(string, "orchestrator:terraform")  # ACI annotation marker; preserved so Terraform-managed objects are identifiable in APIC.
      name_alias  = optional(string, null)                      # Display alias shown in the APIC GUI.
      description = optional(string, null)                      # Free-form description.

      disable_ep_dampening             = optional(bool, false) # Disable endpoint dampening. Off (dampening stays active) by default.
      domain_validation                 = optional(bool, true)  # Validate the correct physical domain before associating a new static path to an EPG.
      enable_mo_streaming               = optional(bool, false) # Enable managed-object change streaming.
      enable_remote_leaf_direct          = optional(bool, false) # Allow remote-leaf-to-remote-leaf direct traffic.
      enforce_subnet_check              = optional(bool, true)  # Enforce subnet checking fabric-wide.
      leaf_opflexp_authenticate_clients = optional(bool, true)  # Require Opflex client certificate authentication on leaf switches.
      leaf_opflexp_use_ssl              = optional(bool, true)  # Require SSL/TLS transport for Opflex on leaf switches.
      opflexp_authenticate_clients      = optional(bool, true)  # Require Opflex client certificate authentication fabric-wide.
      opflexp_ssl_protocols              = optional(list(string), ["TLSv1.2"]) # Subset of: TLSv1 | TLSv1.1 | TLSv1.2. Strongest protocol only by default.
      opflexp_use_ssl                    = optional(bool, true)  # Require SSL/TLS transport for Opflex fabric-wide.
      policy_sync_node_bringup          = optional(bool, true)  # Blacklist a leaf's frontpanel ports until policy download completes on first-time bring-up.
      reallocate_gipo                    = optional(bool, false) # Reallocate GIPo so stretched and non-stretched bridge domains use non-overlapping ranges.
      restrict_infra_vlan_traffic       = optional(bool, true)  # Restrict intra-leaf infra VLAN traffic (APIC 5.0+).
      unicast_xr_ep_learn_disable       = optional(bool, false) # Disable external-router (XR) endpoint learning.
      validate_overlapping_vlans         = optional(bool, true)  # Validate that VLAN IDs do not overlap across domains.
    })
  EOT

  type = object({
    name        = optional(string, null)
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)

    disable_ep_dampening              = optional(bool, false)
    domain_validation                 = optional(bool, true)
    enable_mo_streaming               = optional(bool, false)
    enable_remote_leaf_direct         = optional(bool, false)
    enforce_subnet_check              = optional(bool, true)
    leaf_opflexp_authenticate_clients = optional(bool, true)
    leaf_opflexp_use_ssl              = optional(bool, true)
    opflexp_authenticate_clients      = optional(bool, true)
    opflexp_ssl_protocols             = optional(list(string), ["TLSv1.2"])
    opflexp_use_ssl                   = optional(bool, true)
    policy_sync_node_bringup          = optional(bool, true)
    reallocate_gipo                   = optional(bool, false)
    restrict_infra_vlan_traffic       = optional(bool, true)
    unicast_xr_ep_learn_disable       = optional(bool, false)
    validate_overlapping_vlans        = optional(bool, true)
  })

  validation {
    condition = alltrue([
      for p in var.fabric_wide_settings.opflexp_ssl_protocols : contains(["TLSv1", "TLSv1.1", "TLSv1.2"], p)
    ])
    error_message = "fabric_wide_settings.opflexp_ssl_protocols entries must be a subset of: TLSv1, TLSv1.1, TLSv1.2."
  }
}

variable "port_tracking" {
  description = <<-EOT
    Port Tracking policy (resource aci_port_tracking, class infraPortTrackPol,
    DN uni/infra/trackEqptFabP-{name}) — a fabric singleton. `null` (the default)
    leaves it unmanaged.

    object({
      enabled            = optional(bool, false)      # admin_st on/off. Disabled by default — enable deliberately.
      include_apic_ports = optional(bool, false)       # Include APIC-facing ports when a tracking trigger fires (APIC 5.0+).
      delay              = optional(number, null)      # Port-down delay in seconds, 1-300. null leaves the provider default.
      minlinks           = optional(number, null)      # Minimum fabric links that must stay up before triggering, 0-48. null leaves the provider default.
      annotation         = optional(string, "orchestrator:terraform")
      name_alias         = optional(string, null)
      description        = optional(string, null)
    })
  EOT

  type = object({
    enabled            = optional(bool, false)
    include_apic_ports = optional(bool, false)
    delay              = optional(number, null)
    minlinks           = optional(number, null)
    annotation         = optional(string, "orchestrator:terraform")
    name_alias         = optional(string, null)
    description        = optional(string, null)
  })
  default = null

  validation {
    condition     = var.port_tracking == null || var.port_tracking.delay == null || (var.port_tracking.delay >= 1 && var.port_tracking.delay <= 300)
    error_message = "port_tracking.delay must be between 1 and 300 seconds."
  }
  validation {
    condition     = var.port_tracking == null || var.port_tracking.minlinks == null || (var.port_tracking.minlinks >= 0 && var.port_tracking.minlinks <= 48)
    error_message = "port_tracking.minlinks must be between 0 and 48."
  }
}

variable "coop_policy" {
  description = <<-EOT
    COOP (Council of Oracles Protocol) policy (resource aci_coop_policy, class
    coopPol, DN uni/fabric/pol-default) — a fabric singleton. `null` (the
    default) leaves it unmanaged.

    object({
      type        = optional(string, "strict")  # compatible | strict. "strict" (authenticated COOP only) by default.
      annotation  = optional(string, "orchestrator:terraform")
      name_alias  = optional(string, null)
      description = optional(string, null)
    })
  EOT

  type = object({
    type        = optional(string, "strict")
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
  })
  default = null

  validation {
    condition     = var.coop_policy == null || contains(["compatible", "strict"], var.coop_policy.type)
    error_message = "coop_policy.type must be one of: compatible, strict."
  }
}

variable "isis_domain_policy" {
  description = <<-EOT
    Fabric ISIS domain policy (resource aci_isis_domain_policy, class isisDomPol,
    DN uni/fabric/isisDomP-default) — a fabric singleton. `null` (the default)
    leaves it unmanaged.

    object({
      mtu                 = optional(number, null)     # 256-4352. null leaves the provider default.
      redistrib_metric    = optional(number, null)     # 1-63. null leaves the provider default.
      lsp_fast_flood      = optional(bool, true)        # Flood new LSPs immediately for faster convergence. Enabled by default.
      lsp_gen_init_intvl  = optional(number, null)     # ms, 50-120000.
      lsp_gen_max_intvl   = optional(number, null)     # ms, 50-120000.
      lsp_gen_sec_intvl   = optional(number, null)     # ms, 50-120000.
      spf_comp_init_intvl = optional(number, null)     # ms, 50-120000.
      spf_comp_max_intvl  = optional(number, null)     # ms, 50-120000.
      spf_comp_sec_intvl  = optional(number, null)     # ms, 50-120000.
      isis_level_name     = optional(string, null)     # Name of the ISIS level sub-object.
      isis_level_type     = optional(string, "l1")      # l1 | l2.
      annotation          = optional(string, "orchestrator:terraform")
      name_alias          = optional(string, null)
      description         = optional(string, null)
    })
  EOT

  type = object({
    mtu                 = optional(number, null)
    redistrib_metric    = optional(number, null)
    lsp_fast_flood      = optional(bool, true)
    lsp_gen_init_intvl  = optional(number, null)
    lsp_gen_max_intvl   = optional(number, null)
    lsp_gen_sec_intvl   = optional(number, null)
    spf_comp_init_intvl = optional(number, null)
    spf_comp_max_intvl  = optional(number, null)
    spf_comp_sec_intvl  = optional(number, null)
    isis_level_name     = optional(string, null)
    isis_level_type     = optional(string, "l1")
    annotation          = optional(string, "orchestrator:terraform")
    name_alias          = optional(string, null)
    description         = optional(string, null)
  })
  default = null

  validation {
    condition     = var.isis_domain_policy == null || var.isis_domain_policy.mtu == null || (var.isis_domain_policy.mtu >= 256 && var.isis_domain_policy.mtu <= 4352)
    error_message = "isis_domain_policy.mtu must be between 256 and 4352."
  }
  validation {
    condition     = var.isis_domain_policy == null || var.isis_domain_policy.redistrib_metric == null || (var.isis_domain_policy.redistrib_metric >= 1 && var.isis_domain_policy.redistrib_metric <= 63)
    error_message = "isis_domain_policy.redistrib_metric must be between 1 and 63."
  }
  validation {
    condition = var.isis_domain_policy == null || alltrue([
      for v in [
        var.isis_domain_policy.lsp_gen_init_intvl, var.isis_domain_policy.lsp_gen_max_intvl, var.isis_domain_policy.lsp_gen_sec_intvl,
        var.isis_domain_policy.spf_comp_init_intvl, var.isis_domain_policy.spf_comp_max_intvl, var.isis_domain_policy.spf_comp_sec_intvl
      ] : v == null || (v >= 50 && v <= 120000)
    ])
    error_message = "isis_domain_policy LSP-generation and SPF-computation intervals must each be between 50 and 120000 (ms)."
  }
  validation {
    condition     = var.isis_domain_policy == null || contains(["l1", "l2"], var.isis_domain_policy.isis_level_type)
    error_message = "isis_domain_policy.isis_level_type must be one of: l1, l2."
  }
}

variable "mcp_instance_policy" {
  description = <<-EOT
    Miscabling Protocol (MCP) instance policy (resource aci_mcp_instance_policy,
    class mcpInstPol, DN uni/infra/mcpInstP-default) — a fabric singleton. `null`
    (the default) leaves it unmanaged.

    The shared MCP PDU key is deliberately NOT a field on this object — it is the
    separate, `sensitive = true` variable `mcp_instance_policy_key`, so this
    object's non-secret knobs can be planned/reviewed without redacting the
    whole policy. A sensitive value also cannot itself gate a `for_each` (it
    could leak through the resulting instance key), which is the other reason
    the key lives outside this object.

    object({
      enabled          = optional(bool, true)               # admin_st enabled/disabled. Enabled (loop detection active) by default.
      ctrl             = optional(list(string), [])          # Subset of: pdu-per-vlan | stateful-ha.
      loop_protect_act = optional(string, "port-disable")   # port-disable | none. Disable the port on loop detection by default.
      init_delay_time  = optional(number, null)              # seconds, 0-1800.
      loop_detect_mult = optional(number, null)              # 1-255.
      tx_freq          = optional(number, null)              # seconds, 0-300.
      tx_freq_msec     = optional(number, null)              # ms, 0-999.
      annotation       = optional(string, "orchestrator:terraform")
      name_alias       = optional(string, null)
      description      = optional(string, null)
    })
  EOT

  type = object({
    enabled          = optional(bool, true)
    ctrl             = optional(list(string), [])
    loop_protect_act = optional(string, "port-disable")
    init_delay_time  = optional(number, null)
    loop_detect_mult = optional(number, null)
    tx_freq          = optional(number, null)
    tx_freq_msec     = optional(number, null)
    annotation       = optional(string, "orchestrator:terraform")
    name_alias       = optional(string, null)
    description      = optional(string, null)
  })
  default = null

  validation {
    condition = var.mcp_instance_policy == null || alltrue([
      for c in var.mcp_instance_policy.ctrl : contains(["pdu-per-vlan", "stateful-ha"], c)
    ])
    error_message = "mcp_instance_policy.ctrl entries must be a subset of: pdu-per-vlan, stateful-ha."
  }
  validation {
    condition     = var.mcp_instance_policy == null || contains(["port-disable", "none"], var.mcp_instance_policy.loop_protect_act)
    error_message = "mcp_instance_policy.loop_protect_act must be one of: port-disable, none."
  }
}

variable "mcp_instance_policy_key" {
  description = <<-EOT
    The shared MCP PDU key used to sign Miscabling Protocol packets, required
    only when `mcp_instance_policy` is non-null. Sensitive — provision it out of
    band (e.g. from a secrets manager) rather than committing it to a `.tfvars`
    file. `null` when `mcp_instance_policy` is null.
  EOT
  type        = string
  default     = null
  sensitive   = true
}

variable "error_disable_recovery" {
  description = <<-EOT
    Error Disable Recovery policy (resource aci_error_disable_recovery, class
    edrErrDisRecoverPol, DN uni/infra/edrErrDisRecoverPol-default) — a fabric
    singleton with a nested list of per-event recovery rules. `null` (the
    default) leaves it unmanaged.

    object({
      err_dis_recov_intvl = optional(number, null)   # seconds, 30-65535. null leaves the provider default.
      annotation          = optional(string, "orchestrator:terraform")
      name_alias          = optional(string, null)
      description         = optional(string, null)
      edr_events = optional(map(object({              # Keyed by the event name (a stable natural key).
        event       = string                           # REQUIRED. One of the ACI error-disable event categories (see validation).
        recover     = optional(bool, false)             # Auto-recover from the err-disabled state for this event. Off by default — an operator confirms before the port re-enables.
        annotation  = optional(string, "orchestrator:terraform")
        name_alias  = optional(string, null)
        description = optional(string, null)
      })), {})
    })
  EOT

  type = object({
    err_dis_recov_intvl = optional(number, null)
    annotation          = optional(string, "orchestrator:terraform")
    name_alias          = optional(string, null)
    description         = optional(string, null)
    edr_events = optional(map(object({
      event       = string
      recover     = optional(bool, false)
      annotation  = optional(string, "orchestrator:terraform")
      name_alias  = optional(string, null)
      description = optional(string, null)
    })), {})
  })
  default = null

  validation {
    condition     = var.error_disable_recovery == null || var.error_disable_recovery.err_dis_recov_intvl == null || (var.error_disable_recovery.err_dis_recov_intvl >= 30 && var.error_disable_recovery.err_dis_recov_intvl <= 65535)
    error_message = "error_disable_recovery.err_dis_recov_intvl must be between 30 and 65535 seconds."
  }
  validation {
    condition = var.error_disable_recovery == null || alltrue([
      for k, e in var.error_disable_recovery.edr_events : contains([
        "event-arp-inspection", "event-bpduguard", "event-debug-1", "event-debug-2", "event-debug-3",
        "event-debug-4", "event-debug-5", "event-dhcp-rate-lim", "event-ep-move", "event-ethpm",
        "event-ip-addr-conflict", "event-ipqos-dcbxp-compat-failure", "event-ipqos-mgr-error", "event-link-flap",
        "event-loopback", "event-mcp-loop", "event-psec-violation", "event-sec-violation",
        "event-set-port-state-failed", "event-storm-ctrl", "event-stp-inconsist-vpc-peerlink",
        "event-syserr-based", "event-udld", "unknown"
      ], e.event)
    ])
    error_message = "error_disable_recovery.edr_events[*].event must be one of the documented ACI error-disable event categories (see variables.tf)."
  }
}

variable "endpoint_loop_protection" {
  description = <<-EOT
    Endpoint Loop Protection policy (resource aci_endpoint_loop_protection, class
    epLoopProtectP, DN uni/infra/epLoopProtectP-default) — a fabric singleton.
    `null` (the default) leaves it unmanaged.

    object({
      enabled           = optional(bool, true)                   # admin_st enabled/disabled. Enabled by default.
      action             = optional(list(string), ["port-disable"]) # Subset of: bd-learn-disable | port-disable. Disable the port (the more protective action) by default.
      loop_detect_intvl = optional(number, null)                 # seconds, 30-300.
      loop_detect_mult  = optional(number, null)                 # 1-255.
      annotation        = optional(string, "orchestrator:terraform")
      name_alias        = optional(string, null)
      description       = optional(string, null)
    })
  EOT

  type = object({
    enabled           = optional(bool, true)
    action            = optional(list(string), ["port-disable"])
    loop_detect_intvl = optional(number, null)
    loop_detect_mult  = optional(number, null)
    annotation        = optional(string, "orchestrator:terraform")
    name_alias        = optional(string, null)
    description       = optional(string, null)
  })
  default = null

  validation {
    condition = var.endpoint_loop_protection == null || alltrue([
      for a in var.endpoint_loop_protection.action : contains(["bd-learn-disable", "port-disable"], a)
    ])
    error_message = "endpoint_loop_protection.action entries must be a subset of: bd-learn-disable, port-disable."
  }
  validation {
    condition     = var.endpoint_loop_protection == null || var.endpoint_loop_protection.loop_detect_intvl == null || (var.endpoint_loop_protection.loop_detect_intvl >= 30 && var.endpoint_loop_protection.loop_detect_intvl <= 300)
    error_message = "endpoint_loop_protection.loop_detect_intvl must be between 30 and 300 seconds."
  }
  validation {
    condition     = var.endpoint_loop_protection == null || var.endpoint_loop_protection.loop_detect_mult == null || (var.endpoint_loop_protection.loop_detect_mult >= 1 && var.endpoint_loop_protection.loop_detect_mult <= 255)
    error_message = "endpoint_loop_protection.loop_detect_mult must be between 1 and 255."
  }
}

variable "endpoint_ip_aging_profile" {
  description = <<-EOT
    Endpoint IP Aging Profile (resource aci_endpoint_ip_aging_profile, class
    epIpAgingP, DN uni/infra/ipAgingP-default) — a fabric singleton. `null` (the
    default) leaves it unmanaged.

    object({
      enabled     = optional(bool, true)  # admin_st enabled/disabled. Enabled by default — stale learned endpoint IPs age out rather than lingering indefinitely.
      annotation  = optional(string, "orchestrator:terraform")
      name_alias  = optional(string, null)
      description = optional(string, null)
    })
  EOT

  type = object({
    enabled     = optional(bool, true)
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
  })
  default = null
}

variable "endpoint_controls" {
  description = <<-EOT
    Endpoint Controls policy (resource aci_endpoint_controls, class epControlP,
    DN uni/infra/epCtrlP-default) — a fabric singleton bundling rogue-endpoint
    and IP-duplication detection. `null` (the default) leaves it unmanaged.

    object({
      enabled               = optional(bool, true)   # admin_st enabled/disabled. Enabled (rogue-endpoint detection active) by default.
      hold_intvl             = optional(number, null) # seconds, 300-3600.
      rogue_ep_detect_intvl = optional(number, null) # seconds, 30-3600.
      rogue_ep_detect_mult  = optional(number, null) # 2-65535.
      annotation             = optional(string, "orchestrator:terraform")
      name_alias              = optional(string, null)
      description             = optional(string, null)
    })
  EOT

  type = object({
    enabled               = optional(bool, true)
    hold_intvl            = optional(number, null)
    rogue_ep_detect_intvl = optional(number, null)
    rogue_ep_detect_mult  = optional(number, null)
    annotation            = optional(string, "orchestrator:terraform")
    name_alias            = optional(string, null)
    description           = optional(string, null)
  })
  default = null

  validation {
    condition     = var.endpoint_controls == null || var.endpoint_controls.hold_intvl == null || (var.endpoint_controls.hold_intvl >= 300 && var.endpoint_controls.hold_intvl <= 3600)
    error_message = "endpoint_controls.hold_intvl must be between 300 and 3600 seconds."
  }
  validation {
    condition     = var.endpoint_controls == null || var.endpoint_controls.rogue_ep_detect_intvl == null || (var.endpoint_controls.rogue_ep_detect_intvl >= 30 && var.endpoint_controls.rogue_ep_detect_intvl <= 3600)
    error_message = "endpoint_controls.rogue_ep_detect_intvl must be between 30 and 3600 seconds."
  }
  validation {
    condition     = var.endpoint_controls == null || var.endpoint_controls.rogue_ep_detect_mult == null || (var.endpoint_controls.rogue_ep_detect_mult >= 2 && var.endpoint_controls.rogue_ep_detect_mult <= 65535)
    error_message = "endpoint_controls.rogue_ep_detect_mult must be between 2 and 65535."
  }
}

variable "fabric_node_controls" {
  description = <<-EOT
    Fabric Node Control policies (resource aci_fabric_node_control, class
    fabricNodeControl, DN uni/fabric/nodecontrol-{name}), keyed by name. Unlike
    the other resources in this module, Fabric Node Control is not a singleton —
    multiple named policies can exist and are referenced from fabric node-group
    profiles owned elsewhere. Empty (the default) creates none.

    map(object({
      control     = optional(string, "None")        # Dom | None.
      feature_sel = optional(string, "telemetry")   # analytics | netflow | telemetry.
      annotation  = optional(string, "orchestrator:terraform")
      name_alias  = optional(string, null)
      description = optional(string, null)
    }))
  EOT

  type = map(object({
    control     = optional(string, "None")
    feature_sel = optional(string, "telemetry")
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, v in var.fabric_node_controls : length(k) >= 1 && length(k) <= 64 && can(regex("^[a-zA-Z0-9_.:-]+$", k))
    ])
    error_message = "Every fabric_node_controls key must be 1-64 characters and match ^[a-zA-Z0-9_.:-]+$ (ACI naming rules; it becomes the object name)."
  }
  validation {
    condition = alltrue([
      for k, v in var.fabric_node_controls : contains(["Dom", "None"], v.control)
    ])
    error_message = "Every fabric_node_controls[*].control must be one of: Dom, None."
  }
  validation {
    condition = alltrue([
      for k, v in var.fabric_node_controls : contains(["analytics", "netflow", "telemetry"], v.feature_sel)
    ])
    error_message = "Every fabric_node_controls[*].feature_sel must be one of: analytics, netflow, telemetry."
  }
}

variable "power_supply_redundancy_policies" {
  description = <<-EOT
    Power Supply Redundancy policies (resource aci_power_supply_redundancy_policy,
    class psuInstPol, DN uni/fabric/psuInstP-{name}), keyed by name. Not a
    singleton — multiple named policies can exist and are referenced from switch
    policy groups owned elsewhere. Empty (the default) creates none.

    map(object({
      administrative_state = optional(string, "comb")  # comb | insrc-rdn | n-rdn | not-supp | ps-rdn | rdn | sinin-rdn | unknown.
      annotation            = optional(string, "orchestrator:terraform")
      name_alias            = optional(string, null)
      description           = optional(string, null)
    }))
  EOT

  type = map(object({
    administrative_state = optional(string, "comb")
    annotation           = optional(string, "orchestrator:terraform")
    name_alias           = optional(string, null)
    description          = optional(string, null)
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, v in var.power_supply_redundancy_policies : length(k) >= 1 && length(k) <= 64 && can(regex("^[a-zA-Z0-9_.:-]+$", k))
    ])
    error_message = "Every power_supply_redundancy_policies key must be 1-64 characters and match ^[a-zA-Z0-9_.:-]+$ (ACI naming rules; it becomes the object name)."
  }
  validation {
    condition = alltrue([
      for k, v in var.power_supply_redundancy_policies : contains(
        ["comb", "insrc-rdn", "n-rdn", "not-supp", "ps-rdn", "rdn", "sinin-rdn", "unknown"],
        v.administrative_state
      )
    ])
    error_message = "Every power_supply_redundancy_policies[*].administrative_state must be one of: comb, insrc-rdn, n-rdn, not-supp, ps-rdn, rdn, sinin-rdn, unknown."
  }
}
