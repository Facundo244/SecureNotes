
# Sandbox seguro de agente de IA

## Objetivo

Implementar un entorno aislado para la ejecución de un agente de
inteligencia artificial, aplicando controles de seguridad de Kubernetes
y el principio de mínimo privilegio.

El agente analiza un escenario de diagnóstico de infraestructura
y genera recomendaciones mediante un modelo de IA local.

No ejecuta las recomendaciones ni modifica la infraestructura.

## Arquitectura

- Namespace independiente: `securenotes-ai`.
- Servidor de inferencia: Ollama 0.40.21.
- Modelo: Qwen 2.5 0.5B (397 MB).
- Agente: Python 3.13.18.
- Almacenamiento persistente: PVC de 2 GiB.
- Comunicación interna: TCP 11434.
- Inferencia local mediante CPU.
- Sin dependencia de APIs externas durante la inferencia.

Las imágenes de Ollama y Python se encuentran fijadas mediante
digests SHA256 en los manifiestos.

## Controles de seguridad

- Pod Security Standards Restricted.
- Ejecución con UID y GID 10001.
- Contenedores no privilegiados.
- Escalamiento de privilegios deshabilitado.
- Eliminación de todas las Linux capabilities.
- Perfil Seccomp RuntimeDefault.
- Sistema de archivos raíz de solo lectura.
- Sin montaje del socket de Docker.
- Sin montaje del token de Service Account.
- Límites de CPU y memoria.
- NetworkPolicies Default Deny para ingress y egress.
- Comunicación permitida únicamente entre el agente y Ollama.
- Funcionalidades cloud de Ollama deshabilitadas.

## Requisitos

- Cluster Kubernetes compatible con NetworkPolicies.
- kubectl configurado.
- StorageClass `standard`.
- Conectividad a Internet para descargar las imágenes y el modelo
  durante la instalación inicial.
- Bash.

Entorno utilizado para las pruebas:

- Kubernetes v1.37.0 sobre Kind.
- 4 núcleos de CPU.
- 7.7 GiB de memoria RAM.

## Instalación

Desde la raíz del repositorio:

```bash
bash bonus/ai-sandbox/instalar.sh
```

El script aplica las políticas de seguridad, despliega Ollama
y descarga el modelo si no está disponible.

Durante la descarga inicial se habilita temporalmente el egreso
de Ollama. Esta excepción se elimina antes del despliegue del agente.

El script fue validado sobre una instalación existente.

## Verificación del despliegue

```bash
kubectl get pods,pvc,networkpolicies -n securenotes-ai
```

## Ejecutar el agente

```bash
kubectl exec -n securenotes-ai deployment/ai-agent -- \
  python /app/agente.py
```

El agente genera un diagnóstico utilizando exclusivamente
el servidor de inferencia local.

## Prueba de aislamiento de red

```bash
bash bonus/ai-sandbox/prueba-red-control.sh
```

La prueba crea un namespace temporal con dos pods de referencia.

Se comprueba que el destino es accesible desde el namespace
de control, pero no desde el agente de IA.

Los recursos temporales se eliminan al finalizar.

## Resultados de seguridad

| Comprobación | Resultado |
|---|---|
| Usuario non-root | PASS |
| Grupo no privilegiado | PASS |
| Sin escalamiento de privilegios | PASS |
| Sin capabilities efectivas | PASS |
| Seccomp activo | PASS |
| Filesystem de solo lectura | PASS |
| Sin socket Docker | PASS |
| Sin token de Service Account | PASS |
| Comunicación con Ollama | PASS |
| Bloqueo de Internet (TCP 443) | PASS |
| Bloqueo de acceso a SecureNotes API | PASS |
| Bloqueo de acceso a Redis | PASS |
| Bloqueo de DNS externo (TCP 53) | PASS |
| Destino accesible desde namespace de control | PASS |
| Destino bloqueado desde el agente | PASS |

Resultado: 15 de 15 comprobaciones exitosas.

También se verificó el rechazo de pods que incumplen
Pod Security Restricted.

## Evidencias

Las evidencias obtenidas durante las pruebas se encuentran
en el directorio [evidencias](../evidencias/).

- [Inferencia funcional](../evidencias/inferencia.txt).
- [Inferencia inicial](../evidencias/inferencia-inicial.txt).
- [Seguridad del agente](../evidencias/seguridad-agente.txt).
- [Aislamiento de red](../evidencias/aislamiento-red.txt).
- [Prueba de control](../evidencias/control-red.txt).
- [NetworkPolicies](../evidencias/networkpolicies.yaml).
- [Usuario de Ollama](../evidencias/ollama-usuario.txt).
- [Modelo instalado](../evidencias/modelos.txt).

## Limitaciones

- El modelo de IA puede generar recomendaciones incorrectas.
- Las recomendaciones requieren validación humana.
- El agente tiene una función limitada de diagnóstico y no
  ejecuta acciones autónomas sobre la infraestructura.
- Las NetworkPolicies dependen del soporte del CNI.
- El almacenamiento utiliza local-path, adecuado para
  el laboratorio, pero no para alta disponibilidad.
- El aislamiento no representa una frontera absoluta frente
  al nodo o a administradores del cluster.
- La instalación automatizada se verificó sobre el entorno
  existente, no sobre un cluster completamente nuevo.
- Las imágenes del bonus son independientes de las tres
  imágenes principales de SecureNotes.

## Desinstalación

ADVERTENCIA: este procedimiento elimina el sandbox y su PVC,
incluyendo el modelo descargado.

```bash
kubectl delete namespace securenotes-ai
```

La desinstalación no elimina los recursos principales de SecureNotes.
