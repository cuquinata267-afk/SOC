# Plan de pruebas del SOC

## Objetivo

Comprobar que la ruta de telemetría funciona, que una actividad de prueba produce un evento/alerta interpretable, que los controles de acceso limitan la exposición y que la limpieza cloud es reproducible. Las pruebas se ejecutan solo en sistemas propios y con acciones benignas.

## Reglas de ejecución

- Registrar fecha/hora local, agente, objetivo, operador, pasos, resultado esperado y real.
- No usar malware real, credenciales ajenas, fuerza bruta, explotación ni pruebas contra sistemas de terceros.
- No ejecutar varias simulaciones a la vez. Guardar evidencia antes de limpiar.
- Antes de cada prueba, confirmar que el endpoint de Wazuh muestra `Active` y que el reloj de PC/VM está sincronizado.
- Marcar como **aprobada** solo si se cumple el criterio definido; registrar detecciones no esperadas como hallazgo, no ocultarlas.

## Casos de aceptación

| ID | Categoría | Prueba segura | Resultado esperado | Evidencia |
|---|---|---|---|---|
| INF-01 | Infraestructura | Revisar Terraform plan | Solo VCN, subnet, gateway, route table, security list e instancia descritos; sin recursos inesperados | Plan redactado sin secretos |
| NET-01 | Red | Probar SSH/dashboard desde CIDR autorizado | Acceso permitido por los puertos esperados | Captura de conexión y reglas |
| NET-02 | Red | Probar acceso desde origen no permitido (por ejemplo, red móvil si no está en allowlist) | SSH/443/1514/1515 no accesibles | Resultado con hora y origen, sin escaneo amplio |
| WAZ-01 | Plataforma | Revisar `systemctl` de manager/indexer/dashboard | Servicios activos, dashboard responde por HTTPS desde CIDR permitido | Salida redactada |
| AGT-01 | Agente | Instalar Windows agent y completar enrollment | PC aparece con nombre e ID y estado `Active` | Dashboard con agente y hora |
| EVT-01 | Telemetría | Esperar generación de eventos rutinarios de Windows | Eventos recientes visibles asociados al agente | Consulta/filtro y timestamp |
| EVT-02 | Sysmon | (Opcional) crear y borrar un archivo de texto inofensivo en carpeta de laboratorio | Evento Sysmon de creación/cambio enviado; no se exige alerta de amenaza | Evento Sysmon y evento recibido |
| DET-01 | Detección | Ejecutar una prueba atómica revisada y explícitamente benigna, elegida de un catálogo permitido | Wazuh genera la alerta esperada o se registra por qué no aplica la regla | Nombre de prueba, ID de alerta, regla, hora |
| FIM-01 | Integridad | Añadir y luego retirar un archivo de texto de una carpeta FIM de laboratorio | Wazuh reporta alta/cambio y posterior baja si la carpeta está configurada | Alertas FIM antes/después |
| VUL-01 | Vulnerabilidades | Esperar inventario inicial del agente | Inventario de paquetes y hallazgos conocidos cargados; documentar tiempo de espera | Panel de vulnerabilidades del agente |
| TRI-01 | Triage | Analizar una alerta simulada | Nota con activo, evento, severidad, falso positivo/positivo simulado, decisión y cierre | Registro de incidente en `tests/bitacora.md` |
| SEC-01 | Secretos | Revisar repo y `git status` antes de commit | No existen llaves, passwords, tfvars ni state versionados | Resultado de búsqueda/redacción |
| COST-01 | Costos | Revisar recurso/tamaño/región y consumo antes de `apply` | Perfil dentro de límites gratuitos disponibles; ninguna ampliación de pago | Plan y panel de OCI |
| OPS-01 | Limpieza | Ejecutar `terraform destroy` al cerrar laboratorio | VCN, VM, volúmenes, IPs y reglas del laboratorio eliminados | Plan de destroy y consola OCI |

## Matriz resumida

- **Pruebas de infraestructura:** INF-01, COST-01, OPS-01.
- **Pruebas de integración:** AGT-01, EVT-01, EVT-02, VUL-01.
- **Pruebas funcionales/detección:** DET-01, FIM-01, TRI-01.
- **Pruebas de seguridad de configuración:** NET-01, NET-02, SEC-01.
- **Criterio mínimo de primera demostración:** AGT-01, EVT-01, FIM-01, NET-01, NET-02, SEC-01 y una de DET-01/TRI-01.

## Formato de registro

Duplicar la tabla de `../tests/bitacora.md` por ejecución. Si no hay alerta, comprobar primero servicio, agente, canal, regla, hora y nivel de log. Una prueba fallida no se cambia a aprobada por repetirla sin registrar el intento original.
