
# Bitácora de uso de Inteligencia Artificial

## Información general

- Proyecto: SecureNotes.
- Autor: Facundo Joel Morcillo.
- Herramienta de IA: ChatGPT.
- Fecha: 7 de diciembre de 2026.
- Objetivo: asistencia técnica para el desarrollo,
  hardening, troubleshooting y automatización DevSecOps.

Las propuestas generadas por inteligencia artificial
fueron revisadas, implementadas y verificadas manualmente.

Los prompts y respuestas de esta bitácora son resúmenes
de las interacciones realizadas durante el proyecto.

## Registro 01 - Diseño de arquitectura

### Prompt resumido

Diseñar una aplicación de tres componentes utilizando
Frontend, API REST y una base de datos, priorizando
la seguridad de Docker y Kubernetes.

### Respuesta de la IA

- Frontend desarrollado en Go.
- API REST desarrollada en Go.
- Redis como base de datos.
- Imágenes multi-stage.
- Segmentación de redes.
- Ejecución non-root.

### Decisión humana

Aceptada.

### Justificación

La arquitectura permite demostrar aislamiento,
mínimo privilegio, persistencia y seguridad de
contenedores sin incorporar dependencias innecesarias.

### Validación

- Construcción de tres imágenes.
- Pruebas HTTP.
- Creación y recuperación de notas.
- Despliegue funcional en Docker Compose y Kubernetes.

## Registro 02 - Hardening de contenedores

### Prompt resumido

Aplicar controles de seguridad a los contenedores
sin afectar el funcionamiento de la aplicación.

### Respuesta de la IA

- USER 10001:10001.
- Read-only root filesystem.
- Drop ALL capabilities.
- No new privileges.
- Imágenes base fijadas mediante digest.
- Límites de CPU y memoria.

### Decisión humana

Aceptada y validada mediante pruebas.

### Justificación

Reduce privilegios y limita el impacto potencial
de una vulnerabilidad dentro del contenedor.

### Validación

Inspección de contenedores, verificación de UID,
pruebas funcionales y análisis con Hadolint.

## Registro 03 - Propuesta incorrecta de la IA

### Prompt resumido

Preparar una imagen Redis endurecida que ejecute
el servicio como usuario non-root.

### Propuesta inicial de la IA

Copiar redis.conf al directorio /etc/redis
y ejecutar Redis utilizando ese archivo.

### Problema detectado

Durante las pruebas, Redis no pudo iniciar:

    Fatal error, can't open config file
    '/etc/redis/redis.conf': Permission denied

Se verificaron manualmente los permisos:

    ls -ld /etc/redis

El directorio presentaba permisos dr--r--r--,
sin permiso de ejecución para atravesarlo.

### Decisión humana

Rechazar la configuración inicial por no funcionar
correctamente bajo las restricciones non-root.

No ejecutar Redis como root ni desactivar los
controles de seguridad para solucionar el problema.

### Corrección implementada

    COPY --chown=0:0 --chmod=0444 redis.conf /etc/securenotes-redis.conf

    CMD ["redis-server","/etc/securenotes-redis.conf"]

### Justificación

El archivo permanece en modo de solo lectura,
pero se encuentra en una ubicación accesible
para el usuario de ejecución.

### Validación

- Redis inició correctamente.
- UID 10001.
- Autenticación obligatoria.
- Persistencia funcional.
- Root filesystem de solo lectura.

Este caso demuestra que una propuesta de IA puede
ser incorrecta y requiere validación técnica.

## Registro 04 - Remediación de vulnerabilidades

### Prompt resumido

Analizar los resultados de Trivy sobre la imagen
de Redis y corregir las vulnerabilidades HIGH.

### Hallazgo detectado

CVE-2026-140044, severidad HIGH, reportada
por Trivy en los siguientes paquetes:

- busybox.
- busybox-binsh.
- ssl_client.

### Respuesta de la IA

Actualizar los paquetes afectados y reconstruir
la imagen para realizar un nuevo análisis.

### Decisión humana

Aceptada después de revisar el reporte.

### Corrección implementada

    RUN apk upgrade --no-cache busybox busybox-binsh ssl_client

### Validación

- Reconstrucción de la imagen.
- Nuevo análisis con Trivy.
- 0 vulnerabilidades HIGH detectadas.
- 0 vulnerabilidades CRITICAL detectadas.
- Pruebas funcionales posteriores exitosas.

No se utilizaron exclusiones para ocultar
las vulnerabilidades detectadas.

## Registro 05 - Seguridad de Kubernetes

### Prompt resumido

Implementar Pod Security Standards Restricted
y segmentar la comunicación mediante NetworkPolicies.

### Respuesta de la IA

- Default Deny Ingress y Egress.
- Permitir comunicación Frontend hacia API.
- Permitir comunicación API hacia Redis.
- Permitir resolución DNS cuando sea necesaria.
- Seccomp RuntimeDefault.
- Ejecución non-root.
- Eliminación de capabilities.

### Decisión humana

Aceptada después de realizar pruebas de conectividad.

### Validación

| Prueba | Resultado |
|---|---|
| Frontend hacia API | Permitido |
| Frontend hacia Redis | Bloqueado |
| API hacia Redis | Permitido |
| Redis hacia API | Bloqueado |
| Pod Security Restricted | PASS |
| Persistencia mediante PVC | PASS |

Las pruebas incluyeron contenedores efímeros
de diagnóstico y conexiones directas mediante IP.

## Registro 06 - Corrección de linters

### Hallazgos

Hadolint:

- DL3059: instrucciones RUN consecutivas.

Kube-linter:

- no-anti-affinity en API.
- no-anti-affinity en Frontend.

### Respuesta de la IA

Consolidar instrucciones RUN y configurar
Pod Anti-Affinity.

### Decisión humana

Utilizar preferredDuringSchedulingIgnoredDuringExecution
en lugar de requiredDuringSchedulingIgnoredDuringExecution.

### Justificación

El laboratorio dispone de un único nodo Kubernetes.
Una política obligatoria impediría programar
todas las réplicas.

### Validación

- Hadolint: tres Dockerfiles aprobados.
- Kube-linter: sin errores.
- Despliegues completados correctamente.

No se deshabilitaron las reglas de los linters.

## Registro 07 - Automatización DevSecOps

### Prompt resumido

Diseñar un pipeline GitHub Actions que automatice
los controles de seguridad del proyecto.

### Respuesta de la IA

- Gitleaks.
- Hadolint.
- Kube-linter.
- Docker Build.
- Trivy Security Gate.
- Generación de reportes JSON.
- Herramientas fijadas mediante digest.
- GitHub Actions fijadas mediante commit SHA.

