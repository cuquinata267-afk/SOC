# Manual de OCI, GitHub Secrets y despliegue

El repositorio contiene una acción manual de GitHub para Terraform (`plan`, `apply`, `destroy`). Ansible se ejecuta desde WSL en tu PC, así el acceso SSH se origina desde la IP que limitaste en las reglas de red. No guardes la llave SSH privada en GitHub.

## 1. Datos que debes copiar desde OCI

Entra a OCI Console y verifica primero la **región principal (Home region)** del tenancy. Los recursos Always Free deben crearse en la región principal.

| Dato | Dónde obtenerlo | Uso |
|---|---|---|
| Tenancy OCID | Menú de perfil → Tenancy / detalles del arrendamiento | Autenticación del proveedor OCI |
| User OCID | Menú de perfil → User settings / información del usuario | Autenticación del proveedor OCI |
| Región principal | Selector de región y detalles del tenancy | VM, state y backend |
| Fingerprint de la API key | Perfil → User settings → API Keys → llave creada | Verifica la llave de firma OCI |
| OCID del compartimento | Identity & Security → Compartments → elegir compartimento | Ámbito de los recursos del SOC |
| OCID de imagen Ubuntu ARM64 | Compute → Custom Images/Platform Images o CLI; debe ser Ubuntu 24.04 ARM64 compatible con A1 en la región principal | Sistema operativo de la VM |
| Object Storage namespace | Object Storage & Archive Storage → Overview / Namespace | Backend del state remoto |
| Cuota A1 y volumen disponible | Governance & Administration → Limits, Quotas and Usage; revisar también instancias/volúmenes existentes | Evita rebasar Always Free |

La región inicial del proyecto aparece como `sa-santiago-1` y es solo un ejemplo. Sustitúyela por la **región principal real** de la cuenta si no coincide.

### Crear la API signing key de OCI

1. En OCI: menú de perfil → **User settings** → **API Keys** → **Add API Key**.
2. Genera un par RSA en formato PEM o agrega la llave pública creada localmente. Descarga la llave privada y guárdala fuera del repositorio.
3. Copia el **fingerprint** que muestra OCI.
4. No confundas esta llave con la llave SSH de acceso a Linux. Son llaves distintas.
5. El workflow valida el formato de la llave sin mostrar su contenido. Si la llave está cifrada, configura `OCI_API_KEY_PASSPHRASE`; la passphrase se usa tanto para el backend OCI como para el proveedor Terraform.

### Crear el bucket del estado Terraform

Terraform necesita conservar su state entre ejecuciones de GitHub Actions. El proyecto usa el backend nativo `oci`, no el backend S3 legacy.

1. En Object Storage, selecciona la región principal y el compartimento adecuado.
2. Crea un bucket llamado `soc-terraform-state` (o el nombre que elijas), privado, sin acceso público y con versionado habilitado si la opción está disponible.
3. Copia el namespace exacto y el nombre del bucket para las variables de GitHub.
4. No elimines ni renombres este bucket mientras exista la infraestructura del SOC. El state permite a Terraform actualizar y destruir los recursos correctos.
5. El usuario de la API necesita permisos de lectura/creación/inspección/borrado de objetos en ese bucket, además de permisos para administrar Compute y Networking en el compartimento. Si la política actual del usuario no los incluye, el administrador OCI debe concederlos.

OCI indica 20 GB de Object Storage Always Free agregado en cuentas Always Free; confirma tu consumo actual antes de crear el bucket. El state del SOC es pequeño, pero sigue sujeto al total usado por la tenancy.

## 2. Generar la llave SSH para la VM

Esta llave es independiente de la API key de OCI. En PowerShell:

```powershell
ssh-keygen -t ed25519 -f "$env:USERPROFILE\.ssh\soc_wazuh"
Get-Content "$env:USERPROFILE\.ssh\soc_wazuh.pub"
```

Conserva `soc_wazuh` (sin `.pub`) solo en tu PC. El texto que termina en `.pub` sí puede ir como variable de repositorio porque es una llave pública.

Obtén el CIDR de salida de la PC y agrega `/32`:

```powershell
"$(Invoke-RestMethod https://api.ipify.org)/32"
```

Si esa IP cambia, actualiza las variables antes de volver a ejecutar `apply`. Para abrir el dashboard desde el teléfono por datos móviles, su IP tendría que añadirse al CIDR administrativo; desde la misma Wi-Fi normalmente comparte la IP pública de la PC.

## 3. Crear GitHub Secrets y Variables

En el repositorio `cuquinata267-afk/SOC`: **Settings → Secrets and variables → Actions**.

### Repository secrets

| Nombre | Contenido |
|---|---|
| `OCI_TENANCY_OCID` | OCID del tenancy |
| `OCI_USER_OCID` | OCID del usuario que posee la API key |
| `OCI_FINGERPRINT` | Fingerprint asociado a la API key |
| `OCI_API_PRIVATE_KEY` | Contenido completo de la llave privada PEM de la API OCI, incluidos encabezado y pie |
| `OCI_API_KEY_PASSPHRASE` | Passphrase si protegiste la llave; puede omitirse si no tiene passphrase |
| `OCI_COMPARTMENT_OCID` | OCID del compartimento donde desplegaremos |

Pega la llave privada directamente en el campo Secret de GitHub. No la escribas en un archivo del repositorio ni la mandes por chat.

### Repository variables

| Nombre | Contenido |
|---|---|
| `OCI_REGION` | Región principal, por ejemplo `sa-santiago-1` solo si esa es tu Home region |
| `OCI_NAMESPACE` | Namespace de Object Storage |
| `OCI_STATE_BUCKET` | Bucket privado del state, por ejemplo `soc-terraform-state` |
| `OCI_IMAGE_OCID` | OCID Ubuntu 24.04 ARM64 para la región elegida |
| `SOC_ADMIN_CIDR` | CIDR de la IP desde la que administrarás SSH y dashboard, normalmente `<IP>/32` |
| `SOC_ENDPOINT_CIDR` | CIDR público de la PC Windows que ejecuta el agente, normalmente `<IP>/32` |
| `SOC_ENABLE_AGENT_ENROLLMENT` | `true` antes de registrar el primer agente; cambiar a `false` después para cerrar TCP 1515 |
| `SOC_SSH_PUBLIC_KEY` | Contenido de `soc_wazuh.pub` |

No hace falta crear Customer Secret Keys S3 para este repositorio: el backend OCI nativo usa la API key normal del usuario. Tampoco hace falta crear una GitHub Secret para la llave SSH privada, porque Ansible corre desde tu WSL.

## 4. Ejecutar Terraform desde GitHub

1. Confirma que se completaron todos los secrets y variables. Revisa en particular Home region, cuota A1, CIDR e imagen ARM64.
2. Ve a **Actions → OCI SOC Infrastructure → Run workflow**.
3. Elige `plan` primero. Revisa el job y confirma que solo muestre los recursos de laboratorio: VCN, Internet Gateway, route table, subnet, security list y VM.
4. Si el plan es correcto, vuelve a **Run workflow** y elige `apply`. Esa ejecución crea la infraestructura.
5. Anota la IP pública de la instancia desde la salida del workflow o desde **Compute → Instances → soc-wazuh-lab**.
6. Nunca ejecutar `destroy` salvo que quieras eliminar todos los recursos administrados por este state del SOC.

La concurrencia de GitHub Actions está serializada para impedir que dos operaciones Terraform usen el state a la vez. El backend OCI también implementa bloqueo del state.

## 5. Instalar Wazuh con Ansible desde WSL

Después de que la VM exista, instala Ansible Core y la colección requerida en WSL Ubuntu:

```bash
sudo apt update
sudo apt install -y ansible-core openssh-client
cd /mnt/c/Users/ASUS/Documents/ChatGPT/New\ project\ 2/SOC/infra/ansible
ansible-galaxy collection install -r requirements.yml
cp inventory/hosts.example.ini inventory/hosts.ini
cp /mnt/c/Users/ASUS/.ssh/soc_wazuh ~/.ssh/soc_wazuh
chmod 600 ~/.ssh/soc_wazuh
```

En `inventory/hosts.ini`, reemplaza `REEMPLAZAR_IP_PUBLICA` por la IP de la instancia. En `group_vars/wazuh.yml`, actualiza los CIDR para que coincidan exactamente con las variables de GitHub. Luego:

```bash
ansible -i inventory/hosts.ini wazuh -m ping
ansible-playbook -i inventory/hosts.ini playbook.yml
```

El playbook instala Wazuh all-in-one y limita SSH/dashboard/agent ports con UFW. Descarga el archivo de contraseñas por SCP; el playbook no las imprime. Cambia la contraseña admin y luego instala el Wazuh Agent en esta PC Windows siguiendo `../endpoint/windows/README.md`.

Una vez que el agente esté registrado, cambia la variable `SOC_ENABLE_AGENT_ENROLLMENT` a `false` en GitHub, corre `apply` otra vez para cerrar TCP 1515 en la red OCI, y establece `wazuh_allow_enrollment: false` en `group_vars/wazuh.yml` antes de volver a ejecutar Ansible.

## 6. Acceso desde el teléfono y pruebas

- Entra al dashboard usando `https://<IP_PUBLICA>` desde el navegador.
- El teléfono funcionará como pantalla de consulta, no como agente Wazuh.
- Si el certificado inicial es autofirmado, el aviso corresponde al certificado del laboratorio; conserva la restricción de CIDR.
- Ejecuta pruebas benignas descritas en `PRUEBAS.md` y documenta resultado y evidencia.

## 7. Destruir el laboratorio

Desde GitHub Actions vuelve a ejecutar **OCI SOC Infrastructure** y selecciona `destroy`. Revisa el plan de destrucción antes de confirmar la ejecución. Conserva el bucket de state hasta verificar en OCI que no quedan recursos del SOC; luego puedes eliminarlo desde Object Storage si ya no lo necesitas.

## Referencias oficiales

- Backend OCI nativo y bloqueo de state: <https://developer.hashicorp.com/terraform/language/backend/oci>
- Requisitos y uso de Object Storage para Terraform: <https://docs.oracle.com/en-us/iaas/Content/dev/terraform/object-storage-state.htm>
- Always Free Object Storage: <https://docs.oracle.com/en-us/iaas/Content/FreeTier/freetier_topic-Always_Free_Resources.htm>
- Wazuh Windows Agent: <https://documentation.wazuh.com/current/installation-guide/wazuh-agent/wazuh-agent-package-windows.html>
