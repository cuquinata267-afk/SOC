output "instance_public_ip" {
  description = "IP para SSH, dashboard y configuración inicial del agente; revisar CIDR antes de conectarse."
  value       = oci_core_instance.wazuh.public_ip
}

output "dashboard_url" {
  value = "https://${oci_core_instance.wazuh.public_ip}"
}

output "instance_id" {
  value = oci_core_instance.wazuh.id
}
