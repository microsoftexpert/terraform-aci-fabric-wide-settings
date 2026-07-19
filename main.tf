# ── Keystone: fabric-wide settings ───────────────────────────────────────────────
# infraSetPol is a fabric-global singleton at the fixed DN uni/infra/settings —
# APIC creates it automatically, so this resource only ever changes its
# configuration. It takes no parent DN and no name-based identity of its own.
resource "aci_fabric_wide_settings" "this" {
  name = var.fabric_wide_settings.name

  disable_ep_dampening              = var.fabric_wide_settings.disable_ep_dampening ? "yes" : "no"
  domain_validation                 = var.fabric_wide_settings.domain_validation ? "yes" : "no"
  enable_mo_streaming               = var.fabric_wide_settings.enable_mo_streaming ? "yes" : "no"
  enable_remote_leaf_direct         = var.fabric_wide_settings.enable_remote_leaf_direct ? "yes" : "no"
  enforce_subnet_check              = var.fabric_wide_settings.enforce_subnet_check ? "yes" : "no"
  leaf_opflexp_authenticate_clients = var.fabric_wide_settings.leaf_opflexp_authenticate_clients ? "yes" : "no"
  leaf_opflexp_use_ssl              = var.fabric_wide_settings.leaf_opflexp_use_ssl ? "yes" : "no"
  opflexp_authenticate_clients      = var.fabric_wide_settings.opflexp_authenticate_clients ? "yes" : "no"
  opflexp_ssl_protocols             = var.fabric_wide_settings.opflexp_ssl_protocols
  opflexp_use_ssl                   = var.fabric_wide_settings.opflexp_use_ssl ? "yes" : "no"
  policy_sync_node_bringup          = var.fabric_wide_settings.policy_sync_node_bringup ? "yes" : "no"
  reallocate_gipo                   = var.fabric_wide_settings.reallocate_gipo ? "yes" : "no"
  restrict_infra_vlan_traffic       = var.fabric_wide_settings.restrict_infra_vlan_traffic ? "yes" : "no"
  unicast_xr_ep_learn_disable       = var.fabric_wide_settings.unicast_xr_ep_learn_disable ? "yes" : "no"
  validate_overlapping_vlans        = var.fabric_wide_settings.validate_overlapping_vlans ? "yes" : "no"

  annotation  = var.fabric_wide_settings.annotation
  name_alias  = var.fabric_wide_settings.name_alias
  description = var.fabric_wide_settings.description
}

# ── Port Tracking (fabric singleton, optional) ───────────────────────────────────
# for_each over a 0-or-1 map rather than count — keeps addressing stable and
# avoids the count-based whole-resource churn this module suite's conventions
# rule out, while still letting the caller opt this singleton in or out via `null`.
resource "aci_port_tracking" "this" {
  for_each = var.port_tracking != null ? { "this" = var.port_tracking } : {}

  admin_st           = each.value.enabled ? "on" : "off"
  include_apic_ports = each.value.include_apic_ports ? "yes" : "no"
  delay              = each.value.delay == null ? null : tostring(each.value.delay)
  minlinks           = each.value.minlinks == null ? null : tostring(each.value.minlinks)

  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description
}

# ── COOP Policy (fabric singleton, optional) ─────────────────────────────────────
resource "aci_coop_policy" "this" {
  for_each = var.coop_policy != null ? { "this" = var.coop_policy } : {}

  type = each.value.type

  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description
}

# ── ISIS Domain Policy (fabric singleton, optional) ──────────────────────────────
resource "aci_isis_domain_policy" "this" {
  for_each = var.isis_domain_policy != null ? { "this" = var.isis_domain_policy } : {}

  mtu                 = each.value.mtu == null ? null : tostring(each.value.mtu)
  redistrib_metric    = each.value.redistrib_metric == null ? null : tostring(each.value.redistrib_metric)
  lsp_fast_flood      = each.value.lsp_fast_flood ? "enabled" : "disabled"
  lsp_gen_init_intvl  = each.value.lsp_gen_init_intvl == null ? null : tostring(each.value.lsp_gen_init_intvl)
  lsp_gen_max_intvl   = each.value.lsp_gen_max_intvl == null ? null : tostring(each.value.lsp_gen_max_intvl)
  lsp_gen_sec_intvl   = each.value.lsp_gen_sec_intvl == null ? null : tostring(each.value.lsp_gen_sec_intvl)
  spf_comp_init_intvl = each.value.spf_comp_init_intvl == null ? null : tostring(each.value.spf_comp_init_intvl)
  spf_comp_max_intvl  = each.value.spf_comp_max_intvl == null ? null : tostring(each.value.spf_comp_max_intvl)
  spf_comp_sec_intvl  = each.value.spf_comp_sec_intvl == null ? null : tostring(each.value.spf_comp_sec_intvl)
  isis_level_name     = each.value.isis_level_name
  isis_level_type     = each.value.isis_level_type

  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description
}

# ── MCP Instance Policy (fabric singleton, optional) ─────────────────────────────
# `key` (the shared MCP PDU key) comes from the separate sensitive
# var.mcp_instance_policy_key, not from var.mcp_instance_policy itself — a
# sensitive value cannot gate a for_each, so the non-secret object drives
# for_each/each.value and the secret is wired in as a single extra attribute.
resource "aci_mcp_instance_policy" "this" {
  for_each = var.mcp_instance_policy != null ? { "this" = var.mcp_instance_policy } : {}

  key              = var.mcp_instance_policy_key
  admin_st         = each.value.enabled ? "enabled" : "disabled"
  ctrl             = each.value.ctrl
  loop_protect_act = each.value.loop_protect_act
  init_delay_time  = each.value.init_delay_time == null ? null : tostring(each.value.init_delay_time)
  loop_detect_mult = each.value.loop_detect_mult == null ? null : tostring(each.value.loop_detect_mult)
  tx_freq          = each.value.tx_freq == null ? null : tostring(each.value.tx_freq)
  tx_freq_msec     = each.value.tx_freq_msec == null ? null : tostring(each.value.tx_freq_msec)

  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description
}

# ── Error Disable Recovery (fabric singleton, optional) ──────────────────────────
# edr_event is a classic (SDKv2) repeatable nested block, not a typed
# relation_to_* attribute — rendered with a dynamic block over the typed
# edr_events map so each event rule addresses stably by its event category.
resource "aci_error_disable_recovery" "this" {
  for_each = var.error_disable_recovery != null ? { "this" = var.error_disable_recovery } : {}

  err_dis_recov_intvl = each.value.err_dis_recov_intvl == null ? null : tostring(each.value.err_dis_recov_intvl)

  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description

  dynamic "edr_event" {
    for_each = each.value.edr_events
    content {
      event       = edr_event.value.event
      recover     = edr_event.value.recover ? "yes" : "no"
      name        = edr_event.key
      annotation  = edr_event.value.annotation
      name_alias  = edr_event.value.name_alias
      description = edr_event.value.description
    }
  }
}

# ── Endpoint Loop Protection (fabric singleton, optional) ────────────────────────
resource "aci_endpoint_loop_protection" "this" {
  for_each = var.endpoint_loop_protection != null ? { "this" = var.endpoint_loop_protection } : {}

  admin_st          = each.value.enabled ? "enabled" : "disabled"
  action            = each.value.action
  loop_detect_intvl = each.value.loop_detect_intvl == null ? null : tostring(each.value.loop_detect_intvl)
  loop_detect_mult  = each.value.loop_detect_mult == null ? null : tostring(each.value.loop_detect_mult)

  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description
}

# ── Endpoint IP Aging Profile (fabric singleton, optional) ───────────────────────
resource "aci_endpoint_ip_aging_profile" "this" {
  for_each = var.endpoint_ip_aging_profile != null ? { "this" = var.endpoint_ip_aging_profile } : {}

  admin_st = each.value.enabled ? "enabled" : "disabled"

  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description
}

# ── Endpoint Controls (fabric singleton, optional) ───────────────────────────────
resource "aci_endpoint_controls" "this" {
  for_each = var.endpoint_controls != null ? { "this" = var.endpoint_controls } : {}

  admin_st              = each.value.enabled ? "enabled" : "disabled"
  hold_intvl            = each.value.hold_intvl == null ? null : tostring(each.value.hold_intvl)
  rogue_ep_detect_intvl = each.value.rogue_ep_detect_intvl == null ? null : tostring(each.value.rogue_ep_detect_intvl)
  rogue_ep_detect_mult  = each.value.rogue_ep_detect_mult == null ? null : tostring(each.value.rogue_ep_detect_mult)

  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description
}

# ── Fabric Node Controls (named, for_each) ───────────────────────────────────────
# Not a singleton — keyed by name, the natural key that also becomes each
# object's `name` attribute (and the trailing DN segment).
resource "aci_fabric_node_control" "this" {
  for_each = var.fabric_node_controls

  name        = each.key
  control     = each.value.control
  feature_sel = each.value.feature_sel

  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description
}

# ── Power Supply Redundancy Policies (named, for_each) ───────────────────────────
# Not a singleton — keyed by name, the natural key that also becomes each
# object's `name` attribute (and the trailing DN segment).
resource "aci_power_supply_redundancy_policy" "this" {
  for_each = var.power_supply_redundancy_policies

  name                 = each.key
  administrative_state = each.value.administrative_state

  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description
}
