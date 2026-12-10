# SOC en la nube — laboratorio educativo

Proyecto para desplegar un centro de monitoreo de seguridad (SOC) pequeño en OCI, administrarlo con Terraform y Ansible, y monitorear esta PC Windows como endpoint mediante Wazuh Agent.

> **Estado:** planificación y estructura inicial. Los archivos de infraestructura no crean recursos hasta que se ejecute Terraform. No se han cargado credenciales ni se ha desplegado nada en OCI.

## Finalidad

Aprender el flujo de un SOC en un entorno controlado: recolectar telemetría, detectar eventos, investigar alertas, documentar decisiones y comprobar que los controles de acceso funcionan. Es un laboratorio para una PC y no un SOC de producción.

## Cómo funcionará

1. Terraform crea en OCI una red privada, subred pública controlada y una VM Ubuntu ARM64.
2. Ansible instala Wazuh all-in-one en esa VM (manager, indexer y dashboard) y configura el firewall del sistema.
3. La PC Windows ejecuta Wazuh Agent. Sysmon es opcional y aporta telemetría de procesos, archivos y conexiones.
4. El agente envía eventos al manager por un canal autenticado. La analista revisa alertas desde el navegador de la PC o del teléfono.
5. Las pruebas benignas generan eventos identificables y verifican recepción, detección, investigación y cierre documentado.

## Herramientas

| Herramienta | Uso | Licencia/costo del proyecto |
|---|---|---|
| OCI Always Free | VM, red y almacenamiento dentro de límites elegibles | Sin costo dentro de límites y en región principal; confirmar elegibilidad antes de aplicar |
| Terraform + proveedor OCI | Infraestructura como código | Código abierto; sin tarifa de herramienta |
| Ansible Core | Configuración repetible de Ubuntu/Wazuh | Código abierto; sin tarifa de herramienta |
| Wazuh | SIEM/XDR, agentes, alertas, inventario, FIM y vulnerabilidades | Código abierto; Wazuh Cloud no se usa |
| Sysmon | Telemetría avanzada de Windows | Sysinternals de Microsoft, gratuito |
| Git | Historial del código/configuración | Código abierto |
| GitHub (opcional) | Copia remota y evidencias sin secretos | Plan gratuito sujeto a límites; no requerido para ejecutar el SOC |
| Atomic Red Team (etapa de pruebas) | Simulaciones atómicas controladas | Código abierto; ejecutar solo pruebas revisadas y benignas |

No se incluyen servicios gestionados de pago, escáneres comerciales ni almacenamiento externo de logs.

## Requisitos previos

- Cuenta OCI con acceso a su región principal y a recursos Always Free.
- Terraform CLI **1.12 o superior**, Ansible Core desde WSL/Linux y Git instalados localmente.
- Llave SSH local para acceso administrativo; no se guarda en el repositorio.
- OCID del compartimento, OCID de imagen Ubuntu 24.04 ARM64 compatible con Ampere, y datos de autenticación OCI configurados fuera del código.
- IP/CIDR público actual de la PC para restringir SSH, dashboard y registro/conexión del agente.
- PC Windows con permisos de administrador para instalar el agente y, opcionalmente, Sysmon.

## Estructura

```text
SOC/
├── README.md
├── PLAN.md
├── docs/
│   ├── ARQUITECTURA.md
│   ├── HERRAMIENTAS.md
│   └── PRUEBAS.md
├── endpoint/windows/README.md
├── infra/
│   ├── terraform/       # VCN, reglas de red, instancia ARM64
│   └── ansible/         # Wazuh all-in-one y firewall del host
└── tests/               # Casos de aceptación y evidencias
```

## Próximos pasos

1. Completar prerequisitos de OCI/GitHub en `docs/MANUAL_OCI_GITHUB.md`.
2. Crear un bucket privado de estado en OCI y registrar las variables/secrets del repositorio.
3. Ejecutar `OCI SOC Infrastructure` desde GitHub Actions con operación `plan`; revisar cambios.
4. Ejecutar nuevamente con operación `apply` para aprovisionar la VM.
5. Desde WSL Ubuntu, ejecutar Ansible contra la VM desde tu IP autorizada.
6. Recuperar la credencial inicial de Wazuh de forma protegida, cambiarla y conectar el agente de Windows.
7. Ejecutar las pruebas de `docs/PRUEBAS.md`; al cerrar el laboratorio, conservar evidencias y usar `destroy` en el workflow.

## Aviso sobre capacidad y rendimiento

El diseño inicial apunta a VM.Standard.A1.Flex con 2 OCPU, 12 GB RAM y disco de arranque de 100 GB. Wazuh publica una referencia de 4 vCPU, 8 GiB RAM y 50 GB para 1–25 agentes; por eso este perfil gratuito es una **prueba de laboratorio con CPU por debajo de la recomendación**, no una garantía de rendimiento. Se limitará a un endpoint y retención corta. Si la VM no soporta indexación estable, moveremos Wazuh a una VM local o reduciremos telemetría antes de ampliar recursos.

## Seguridad básica

- Nunca abrir SSH, dashboard o puertos del agente a `0.0.0.0/0`.
- Dashboard HTTPS y SSH limitados al CIDR administrativo; puertos 1514/1515 limitados al CIDR de la PC. Para abrir el dashboard desde el teléfono por datos móviles, añadir también su IP pública temporal al CIDR administrativo o usar la misma Wi-Fi.
- No guardar OCID sensibles, llaves, contraseñas, tokens ni archivos `terraform.tfstate` en Git.
- La regla de red del proveedor cloud y el firewall UFW del host deben coincidir.
- Las simulaciones serán benignas, autorizadas y sobre el equipo propio; no se descargará malware.
- Usar el dashboard desde el teléfono solo como interfaz de consulta. Android no tiene agente Wazuh oficial en este proyecto.

## Referencias oficiales

- OCI Always Free: <https://docs.oracle.com/en-us/iaas/Content/FreeTier/freetier_topic-Always_Free_Resources.htm>
- Wazuh Quickstart y requisitos: <https://documentation.wazuh.com/current/quickstart.html>
- Agente Wazuh para Windows: <https://documentation.wazuh.com/current/installation-guide/wazuh-agent/wazuh-agent-package-windows.html>
- Recopilación de Sysmon: <https://documentation.wazuh.com/current/user-manual/capabilities/log-data-collection/configuration.html>
