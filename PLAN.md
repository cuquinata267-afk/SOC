# Plan del proyecto SOC

## 1. Propósito

Implementar un SOC educativo en la nube que centralice eventos de la PC Windows de Natalia y permita practicar detección, análisis y respuesta inicial a incidentes con herramientas gratuitas/open source.

## 2. Objetivos

- Aprovisionar una VM Wazuh en OCI mediante Terraform reproducible.
- Endurecer el acceso de red y el host, aplicando mínimo privilegio.
- Automatizar instalación y configuración con Ansible.
- Registrar una PC Windows como agente gestionado; agregar Sysmon si es compatible y aprobado.
- Validar recolección, generación de alertas, investigación, documentación y limpieza.
- Mantener el coste cloud en cero dentro de límites Always Free, con revisión manual antes de cualquier cambio que pueda excederlos.

## 3. Alcance

### Incluye

- Una VM OCI, un agente Windows, dashboard Wazuh.
- Inventario del endpoint, eventos Windows/Sysmon, File Integrity Monitoring, evaluación de configuración y vulnerabilidades que soporten los módulos de Wazuh.
- Pruebas benignas, casos de aceptación, capturas y bitácora de incidentes simulados.
- Código Terraform/Ansible y guía de despliegue/destrucción.

### Fuera de alcance para la primera versión

- SOC productivo, alta disponibilidad, soporte 24/7, SLA o retención regulatoria.
- Monitorización de tráfico completo, NIDS/Suricata, honeypot, SOAR, SIEM comercial.
- Recolección exhaustiva de Android; el teléfono se usará para consultar el dashboard.
- Automatización que bloquee cuentas, mate procesos o cambie controles del endpoint.
- AWS y servicios de pago.

## 4. Arquitectura funcional

```text
Windows (Wazuh Agent; Sysmon opcional)
       │ eventos autenticados TCP 1514
       └── registro inicial TCP 1515, solo desde CIDR permitido
                    ↓
OCI VCN → Ubuntu ARM64 → Wazuh Manager + Indexer + Dashboard
                    ↑                         │
       SSH desde IP administrativa           └── HTTPS 443 desde IP administrativa
```

El endpoint inicia conexiones salientes hacia la VM. Las reglas de ingreso siguen restringidas al CIDR público de la PC y al CIDR administrativo. Si el proveedor de Internet cambia la IP, se actualizará el CIDR con revisión y luego se aplicará Terraform; no se abrirá a todo Internet.

Terraform se ejecuta desde un workflow manual de GitHub Actions (`plan`, `apply` o `destroy`) con state remoto bloqueado en un bucket privado de OCI. Ansible se ejecuta desde WSL en la PC autorizada; no almacenamos ni exponemos la llave SSH privada en GitHub.

## 5. Etapas y entregables

| Etapa | Trabajo | Entregable / criterio de salida |
|---|---|---|
| 0. Preparación | Confirmar región principal, cuota, arquitectura de PC, CIDR y elegibilidad OCI | Lista de prerequisitos completa; sin secretos en el repositorio |
| 1. Diseño | Revisar VCN, puertos, tamaños, retención y plan de pruebas | Arquitectura aprobada y variables identificadas |
| 2. Infraestructura | Terraform crea red, firewall cloud, VM y llave autorizada | `terraform plan` revisado; instancia accesible desde IP permitida |
| 3. Configuración | Ansible instala Wazuh y activa firewall UFW | Servicios activos, dashboard HTTPS disponible solo desde CIDR permitido |
| 4. Endpoint | Instalar agente Windows; Sysmon opcional | Agente activo y visible como `Active`; eventos recientes llegan al manager |
| 5. Validación | Ejecutar pruebas benignas por categorías | Casos aprobados/fallidos con evidencia, hora y observaciones |
| 6. Operación didáctica | Triage, severidad, decisión, cierre y recomendaciones | Al menos un registro de incidente simulado completo |
| 7. Limpieza | Desregistrar agente, conservar evidencias mínimas y destruir infraestructura | `terraform destroy` exitoso y recursos revisados en OCI |

## 6. Roles

- **Analista (Natalia):** autoriza las pruebas, ejecuta simulaciones y documenta decisiones.
- **Plataforma (automatizada):** Terraform y Ansible; cambios reproducibles y revisables.
- **Endpoint:** PC propia, con agente; se revoca o desinstala al cerrar el laboratorio.

## 7. Criterios de aceptación globales

1. `terraform plan` presenta solo los recursos descritos y usa la región principal/recursos elegibles.
2. SSH y dashboard no responden desde redes externas no permitidas.
3. Wazuh Manager, Indexer y Dashboard están activos.
4. La PC aparece como activa y eventos nuevos se pueden buscar por agente y tiempo.
5. Al menos 5 casos de aceptación se completan: conectividad, evento benigno, FIM, detección disponible y control de acceso.
6. Cada alerta se puede explicar como hallazgo, falso positivo o prueba esperada; no se interpreta una ausencia de alerta como prueba de ausencia de amenazas.
7. El procedimiento de destrucción elimina recursos sin dejar discos, IPs o gateways huérfanos.

## 8. Riesgos y respuestas

| Riesgo | Respuesta |
|---|---|
| Capacidad insuficiente en Ampere Always Free | Reintentar luego en la región principal o ajustar el momento; no pasar a recursos pagos sin decisión explícita |
| 2 OCPU limitan Indexer/Wazuh | Un endpoint, baja tasa de eventos y retención corta; usar alternativa local si no es estable |
| IP pública dinámica | Variable CIDR y actualización de reglas; nunca `0.0.0.0/0` |
| Credenciales expuestas | `tfvars`, state, llaves y passwords fuera de Git; rotar si se exponen |
| IP pública o dashboard atacable | Allowlist, UFW, contraseña fuerte, sin puertos abiertos globalmente |
| Alertas sin contexto | Casos de prueba controlados, notas, línea temporal y decisión analítica |
| Consumo accidental | Confirmar plan antes de aplicar, revisar etiquetas/costos y destruir al finalizar |
