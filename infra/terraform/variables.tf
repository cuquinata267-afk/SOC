variable "tenancy_ocid" {
  type      = string
  sensitive = true
}
variable "user_ocid" {
  type      = string
  sensitive = true
}
variable "fingerprint" {
  type      = string
  sensitive = true
}
variable "private_key_path" {
  type      = string
  sensitive = true
}
variable "private_key_password" {
  type      = string
  sensitive = true
  default   = ""
}
variable "region" {
  description = "Debe ser la región principal de la tenancy para recursos Always Free."
  type        = string
  default     = "sa-santiago-1"
}
variable "compartment_ocid" {
  type      = string
  sensitive = true
}
variable "image_ocid" {
  description = "OCID de imagen Ubuntu 24.04 ARM64 compatible con VM.Standard.A1.Flex en la región elegida."
  type        = string
}
variable "ssh_public_key" {
  description = "Contenido de la llave pública SSH local; nunca la llave privada."
  type        = string
  sensitive   = true
}
variable "admin_cidr" {
  description = "CIDR público autorizado para SSH y dashboard, por ejemplo la IP actual seguida de /32."
  type        = string
  validation {
    condition     = var.admin_cidr != "0.0.0.0/0" && can(cidrhost(var.admin_cidr, 0))
    error_message = "admin_cidr debe ser un CIDR válido y no puede ser 0.0.0.0/0."
  }
}
variable "endpoint_cidr" {
  description = "CIDR público autorizado para el endpoint Windows, normalmente IP actual/32."
  type        = string
  validation {
    condition     = var.endpoint_cidr != "0.0.0.0/0" && can(cidrhost(var.endpoint_cidr, 0))
    error_message = "endpoint_cidr debe ser un CIDR válido y no puede ser 0.0.0.0/0."
  }
}
variable "enable_agent_enrollment" {
  description = "Mantener true para registrar el agente inicial; poner false y aplicar tras enrollment para cerrar TCP/1515."
  type        = bool
  default     = true
}
variable "instance_shape" {
  type    = string
  default = "VM.Standard.A1.Flex"
}
variable "ocpus" {
  description = "Perfil inicial objetivo del laboratorio gratuito."
  type        = number
  default     = 2
}
variable "memory_gb" {
  type    = number
  default = 12
}
variable "boot_volume_size_gb" {
  type    = number
  default = 100
  validation {
    condition     = var.boot_volume_size_gb <= 200
    error_message = "El volumen de arranque no debe superar el límite Always Free total indicado en el plan."
  }
}
variable "vcn_cidr" {
  type    = string
  default = "10.20.0.0/16"
}
variable "subnet_cidr" {
  type    = string
  default = "10.20.1.0/24"
}
variable "instance_name" {
  type    = string
  default = "soc-wazuh-lab"
}
