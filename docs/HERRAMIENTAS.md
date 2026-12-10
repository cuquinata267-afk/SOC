# Herramientas y decisiones

| Herramienta | Rol | Decisión de uso |
|---|---|---|
| Oracle Cloud Infrastructure | Cómputo y red | A1 Flex dentro de Always Free si hay capacidad y la cuenta/región es elegible. Confirmar uso antes de aplicar. |
| Terraform | Provisionamiento declarativo | Guarda el estado local fuera del repo; `plan` obligatorio antes de `apply`. |
| OCI Terraform Provider | API de OCI | Autenticación por variables/archivo OCI local; nunca pegar llaves en `.tf` o Git. |
| Ansible Core | Configuración de SO/servicios | Ejecutado desde WSL/Linux; acceso SSH restringido. |
| Wazuh | SIEM/XDR | Paquete all-in-one oficial para el laboratorio. Componentes en una VM. |
| Wazuh Agent para Windows | Telemetría y respuesta del endpoint | Instalar desde el paquete oficial; comunicación autenticada con manager. |
| Sysmon | Telemetría de Windows | Opcional, gratuito; instalar con configuración revisada y evento channel agregado al agente. |
| Atomic Red Team | Emulación controlada | Etapa posterior. Ejecutar una técnica por vez, revisar prerrequisitos/impacto y limpiar. Nada de malware real. |
| Git/GitHub | Versionado | Git local requerido; remoto opcional. `.tfstate`, `tfvars`, llaves, logs sensibles y contraseñas se excluyen. |

## Alternativas descartadas para la primera iteración

- **AWS:** créditos de alta limitados en tiempo; no ofrece una VM Wazuh grande y permanente dentro de los límites base apropiados para el requisito gratuito.
- **Security Onion:** más consumo de recursos de lo apropiado para la VM gratuita pequeña.
- **Suricata/NIDS:** se considerará después de validar el flujo endpoint; capturar tráfico de red en cloud requiere diseño de visibilidad adicional.
- **SOAR/honeypot:** más complejidad y riesgo/carga que valor para la primera entrega.

## Requisitos locales

- Terraform CLI y proveedor OCI (descargado por Terraform).
- Ansible Core (recomendado dentro de WSL Ubuntu para compatibilidad).
- OpenSSH, Git, PowerShell de Windows y navegador moderno.
- Permisos de administrador para instalar el agente y Sysmon.

## Seguridad de credenciales

- Terraform lee credenciales OCI desde `~/.oci/config` o mecanismo equivalente no versionado.
- `terraform.tfvars` local con CIDR e IDs; se mantiene ignorado por Git.
- Nunca almacenar password Wazuh en archivos de inventario versionados.
- No imprimir secretos en salida Ansible ni compartir capturas con contraseñas visibles.
