locals {
  ingress_rules = concat(
    [
      {
        source = var.admin_cidr
        port   = 22
        label  = "SSH admin"
      },
      {
        source = var.admin_cidr
        port   = 443
        label  = "Wazuh dashboard HTTPS"
      },
      {
        source = var.endpoint_cidr
        port   = 1514
        label  = "Wazuh agent events"
      },
    ],
    var.enable_agent_enrollment ? [
      {
        source = var.endpoint_cidr
        port   = 1515
        label  = "Wazuh agent enrollment (close after registration)"
      },
    ] : [],
  )
}

resource "oci_core_vcn" "soc" {
  compartment_id = var.compartment_ocid
  display_name   = "soc-lab-vcn"
  cidr_block     = var.vcn_cidr
  dns_label      = "soclab"
}

resource "oci_core_internet_gateway" "soc" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.soc.id
  display_name   = "soc-lab-igw"
  enabled        = true
}

resource "oci_core_route_table" "soc" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.soc.id
  display_name   = "soc-lab-route-table"

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.soc.id
  }
}

resource "oci_core_security_list" "soc" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.soc.id
  display_name   = "soc-lab-restricted-ingress"

  dynamic "ingress_security_rules" {
    for_each = local.ingress_rules
    content {
      protocol    = "6"
      source      = ingress_security_rules.value.source
      source_type = "CIDR_BLOCK"
      description = ingress_security_rules.value.label
      tcp_options {
        min = ingress_security_rules.value.port
        max = ingress_security_rules.value.port
      }
    }
  }

  egress_security_rules {
    protocol         = "all"
    destination      = "0.0.0.0/0"
    destination_type = "CIDR_BLOCK"
    description      = "Salida para paquetes y actualizaciones"
  }
}

resource "oci_core_subnet" "soc" {
  compartment_id             = var.compartment_ocid
  vcn_id                     = oci_core_vcn.soc.id
  display_name               = "soc-lab-public-subnet"
  cidr_block                 = var.subnet_cidr
  route_table_id             = oci_core_route_table.soc.id
  security_list_ids          = [oci_core_security_list.soc.id]
  prohibit_public_ip_on_vnic = false
  dns_label                  = "wazuh"
}

resource "oci_core_instance" "wazuh" {
  compartment_id      = var.compartment_ocid
  availability_domain = data.oci_identity_availability_domains.ads.availability_domains[0].name
  display_name        = var.instance_name
  shape               = var.instance_shape

  shape_config {
    ocpus         = var.ocpus
    memory_in_gbs = var.memory_gb
  }

  source_details {
    source_type             = "image"
    source_id               = var.image_ocid
    boot_volume_size_in_gbs = var.boot_volume_size_gb
  }

  create_vnic_details {
    subnet_id        = oci_core_subnet.soc.id
    assign_public_ip = true
    display_name     = "soc-wazuh-vnic"
    hostname_label   = "socwazuh"
  }

  metadata = {
    ssh_authorized_keys = var.ssh_public_key
  }

  freeform_tags = {
    project     = "soc-lab"
    environment = "educational"
    managed-by  = "terraform"
  }
}

data "oci_identity_availability_domains" "ads" {
  compartment_id = var.tenancy_ocid
}
