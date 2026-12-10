# Arquitectura del SOC

## Diagrama

```mermaid
flowchart LR
    subgraph Endpoint[PC propia]
        Sysmon[Sysmon opcional]
        Agent[Wazuh Agent]
        Sysmon --> Agent
    end
    subgraph OCI[OCI Always Free, sujeto a límites]
        VCN[VCN y reglas restrictivas]
        VM[Ubuntu ARM64]
        Manager[Wazuh Manager]
        Indexer[Wazuh Indexer]
        UI[Wazuh Dashboard HTTPS]
        VCN --> VM --> Manager
        VM --> Indexer
        VM --> UI
    end
    Agent -->|TCP 1514| Manager
    Agent -.->|TCP 1515 durante registro| Manager
    Admin[PC/teléfono, navegador] -->|HTTPS 443 desde CIDR permitido| UI
    Operator[PC administrativa, SSH] -->|TCP 22 desde CIDR permitido| VM
```

## Componentes y flujo

1. **OCI VCN:** red virtual, subred pública para salida/entrada controlada, Internet Gateway y reglas ingress acotadas por CIDR.
2. **VM:** Ubuntu Server ARM64 24.04; propuesta inicial Ampere A1 Flex, 2 OCPU, 12 GB RAM y disco de 100 GB. El tamaño final depende de disponibilidad y de que sea elegible para Always Free.
3. **Wazuh all-in-one:** Manager analiza los eventos, Indexer guarda alertas y Dashboard permite consultarlas. La instalación oficial admite AARCH64 y Ubuntu 24.04.
4. **Agente Windows:** canal autenticado al manager; el endpoint inicia la comunicación. El registro usa el mecanismo de enrollment de Wazuh, restringido al CIDR de origen.
5. **Sysmon opcional:** complemento de telemetría para procesos, conexiones y actividad de archivos. Wazuh debe configurarse para leer `Microsoft-Windows-Sysmon/Operational`.
6. **Ansible:** instala componentes, crea firewall UFW y evita imprimir secretos generados.

## Puertos

| Puerto/protocolo | Dirección | Motivo | Origen permitido |
|---|---|---|---|
| 22/TCP | Ingreso VM | SSH de administración | CIDR administrativo |
| 443/TCP | Ingreso VM | Dashboard HTTPS | CIDR administrativo |
| 1514/TCP | Ingreso VM | Eventos de agentes | CIDR de endpoint |
| 1515/TCP | Ingreso VM | Enrollment del agente | CIDR de endpoint; abrir durante registro y cerrar si la operación lo permite |
| salida | Egreso VM | Repositorios/actualizaciones y respuestas | Según política egress del laboratorio |

El puerto 55000/API no se publica a Internet. El puerto 1516 de clúster no se usa. No se abre 5601: se emplea HTTPS 443 del dashboard. El teléfono llega al dashboard si está en la misma Wi-Fi/NAT que el CIDR administrativo; por datos móviles necesita que se agregue temporalmente su IP pública al allowlist.

## Límites asumidos

- VM única: punto único de falla y sin redundancia.
- Un endpoint activo. No representa cobertura de toda una organización.
- CIDR público puede cambiar; mantener actualizado el allowlist.
- Dashboard puede usar certificado inicial/autofirmado; el navegador avisará. No se debe omitir la restricción de red por este aviso.
- 2 OCPU está por debajo de la recomendación de 4 vCPU de Wazuh para 1–25 agentes. Limitar eventos y retención; revisar uso de CPU, RAM y disco.
