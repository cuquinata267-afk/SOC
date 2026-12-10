# Endpoint Windows

La PC Windows propia será el endpoint monitoreado. El teléfono puede abrir el Dashboard Wazuh en el navegador, pero no se considera agente.

## Instalación prevista

1. Confirmar que la VM está desplegada, que el puerto TCP 1514 está permitido desde el CIDR público actual de esta PC, y que Wazuh está activo.
2. Descargar el instalador MSI del agente desde la página oficial de Wazuh. Verificar versión y firma/checksum publicados antes de instalar.
3. Instalar como administrador configurando `WAZUH_MANAGER=<IP pública de la VM>` y el nombre del agente `PC-NATALIA`.
4. Iniciar `WazuhSvc` y comprobar que el endpoint aparece `Active` en el dashboard.
5. Opcional: instalar Sysmon desde Microsoft Sysinternals con configuración revisada. Configurar el agente para leer el canal `Microsoft-Windows-Sysmon/Operational`.
6. Hacer una acción inocua en una carpeta de laboratorio y verificar que el evento aparece asociado al endpoint.

## Parámetros operativos

- **Manager:** IP pública reservada/efímera que entregue OCI; documentarla en el archivo local de inventario, no incrustarla en una imagen pública.
- **Puertos:** 1514/TCP para eventos y 1515/TCP para enrollment cuando se requiera; ambos limitados al CIDR de la PC.
- **Credenciales:** no usar claves de registro publicadas. Para un endpoint, preferir procedimiento de enrollment con autenticación/llave controlada y rotar cualquier secreto temporal.
- **Firewall Windows:** las conexiones son salientes hacia la VM. Revisar política local si no aparece activo.
- **Red:** si cambia la IP pública de la PC, actualizar el allowlist cloud y UFW desde la sesión de administración permitida.

Guía oficial: <https://documentation.wazuh.com/current/installation-guide/wazuh-agent/wazuh-agent-package-windows.html>
