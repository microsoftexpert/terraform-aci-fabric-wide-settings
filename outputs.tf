output "id" {
  description = <<-EOT
    Distinguished Name (DN) of the fabric-wide settings policy — uni/infra/settings.
    This is the fabric's single infraSetPol singleton; there is no downstream
    module that composes under it (every resource in this module is an
    independent fabric/infra-scoped policy referenced elsewhere by name, not by
    nesting under this DN).
  EOT
  value       = aci_fabric_wide_settings.this.id
}

output "port_tracking_dn" {
  description = "DN of the managed Port Tracking policy (uni/infra/trackEqptFabP-{name}), or null when var.port_tracking is null."
  value       = try(aci_port_tracking.this["this"].id, null)
}

output "coop_policy_dn" {
  description = "DN of the managed COOP policy (uni/fabric/pol-{name}), or null when var.coop_policy is null."
  value       = try(aci_coop_policy.this["this"].id, null)
}

output "isis_domain_policy_dn" {
  description = "DN of the managed ISIS domain policy (uni/fabric/isisDomP-{name}), or null when var.isis_domain_policy is null."
  value       = try(aci_isis_domain_policy.this["this"].id, null)
}

output "mcp_instance_policy_dn" {
  description = "DN of the managed MCP instance policy (uni/infra/mcpInstP-{name}), or null when var.mcp_instance_policy is null."
  value       = try(aci_mcp_instance_policy.this["this"].id, null)
}

output "error_disable_recovery_dn" {
  description = "DN of the managed Error Disable Recovery policy (uni/infra/edrErrDisRecoverPol-{name}), or null when var.error_disable_recovery is null."
  value       = try(aci_error_disable_recovery.this["this"].id, null)
}

output "endpoint_loop_protection_dn" {
  description = "DN of the managed Endpoint Loop Protection policy (uni/infra/epLoopProtectP-{name}), or null when var.endpoint_loop_protection is null."
  value       = try(aci_endpoint_loop_protection.this["this"].id, null)
}

output "endpoint_ip_aging_profile_dn" {
  description = "DN of the managed Endpoint IP Aging Profile (uni/infra/ipAgingP-{name}), or null when var.endpoint_ip_aging_profile is null."
  value       = try(aci_endpoint_ip_aging_profile.this["this"].id, null)
}

output "endpoint_controls_dn" {
  description = "DN of the managed Endpoint Controls policy (uni/infra/epCtrlP-{name}), or null when var.endpoint_controls is null."
  value       = try(aci_endpoint_controls.this["this"].id, null)
}

output "fabric_node_control_dns" {
  description = "Map of fabric_node_controls key => Fabric Node Control DN (uni/fabric/nodecontrol-{name})."
  value       = { for k, r in aci_fabric_node_control.this : k => r.id }
}

output "power_supply_redundancy_policy_dns" {
  description = "Map of power_supply_redundancy_policies key => Power Supply Redundancy Policy DN (uni/fabric/psuInstP-{name})."
  value       = { for k, r in aci_power_supply_redundancy_policy.this : k => r.id }
}
