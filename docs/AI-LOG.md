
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


## Resumen de decisiones técnicas

| Prompt resumido | Salida de la IA | Decisión | Justificación |
|---|---|---|---|
| Diseñar la arquitectura de SecureNotes | Frontend y API en Go, Redis | Aceptada | Arquitectura sencilla que permite demostrar aislamiento y persistencia. |
| Endurecer los contenedores | Non-root, capacidades eliminadas y filesystem de solo lectura | Aceptada | Aplicación del principio de mínimo privilegio. |
| Configurar Redis sin privilegios | Utilizar /etc/redis/redis.conf | Rechazada | Los permisos del directorio impedían iniciar Redis. |
| Corregir vulnerabilidades de Redis | Actualizar los paquetes afectados | Aceptada | Trivy dejó de detectar vulnerabilidades HIGH y CRITICAL. |
| Implementar seguridad en Kubernetes | PSS Restricted y NetworkPolicies | Aceptada | Las pruebas confirmaron el aislamiento requerido. |
| Corregir advertencias de los linters | Consolidar instrucciones RUN y configurar Anti-Affinity | Aceptada | Se corrigieron los hallazgos sin deshabilitar las reglas. |
| Automatizar controles de seguridad | Pipeline con Gitleaks, Hadolint, Kube-linter y Trivy | Aceptada | Se comprobó el bloqueo automático de imágenes vulnerables. |
| Publicar imágenes en GHCR | Publicación automática de imágenes aprobadas | Modificada | Se limitó posteriormente a ejecuciones manuales para conservar las referencias auditadas. |
| Generar SBOM sin privilegios | Ejecutar Syft como usuario non-root | Modificada | Fue necesario incorporar un tmpfs escribible para resolver errores de permisos. |
| Firmar imágenes sin claves privadas | Cosign Keyless mediante OIDC | Aceptada | Permite verificar la identidad del firmante sin almacenar claves privadas persistentes. |
| Diagnosticar errores de ejecución | Investigar arquitectura, binarios y almacenamiento | Modificada | Las pruebas descartaron una incompatibilidad de arquitectura y orientaron el diagnóstico al almacenamiento local. |
| Preparar la auditoría final | Verificar digests, firmas, vulnerabilidades y secretos | Aceptada | Permite respaldar los resultados mediante evidencias reproducibles. |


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


### Decisión humana

Aceptar la implementación del pipeline y establecer
un control obligatorio de vulnerabilidades antes
de publicar las imágenes.

### Justificación

La automatización permite detectar problemas de seguridad
durante el desarrollo y evita publicar imágenes que no
cumplan con los requisitos establecidos.

### Validación

- Ejecución exitosa de GitHub Actions.
- Tres imágenes construidas y escaneadas.
- Reportes JSON almacenados como artifacts.
- Creación de una rama de pruebas denominada
  test/security-gate-failure.
- Eliminación temporal de la actualización de paquetes
  vulnerables de Redis.
- Bloqueo correcto del pipeline con código de salida 1.

### Evidencias

- [Pipeline exitoso](https://github.com/Facundo244/SecureNotes/actions/runs/47934332083)
- [Pipeline fallido intencionalmente](https://github.com/Facundo244/SecureNotes/actions/runs/47939282394)

La modificación vulnerable no fue incorporada a la rama main.

## Registro 08 - Publicación de imágenes en GHCR

### Prompt resumido

Implementar la publicación de las tres imágenes Docker
en un registro público, garantizando que las imágenes
publicadas sean las mismas que aprobaron los controles
de seguridad.

### Respuesta de la IA

- Utilizar GitHub Container Registry.
- Almacenar temporalmente las imágenes aprobadas
  como artifacts del pipeline.
- Descargar las imágenes en un job de publicación.
- Autenticarse mediante GITHUB_TOKEN.
- Publicar etiquetas de versión y commit.
- Registrar los digests SHA256.

### Decisión humana

Aceptar la propuesta y publicar únicamente las imágenes
que superaron los controles de seguridad.

Posteriormente, limitar la publicación a ejecuciones
manuales desde la rama main.

### Justificación

Evitar reconstrucciones innecesarias y modificaciones
de las imágenes utilizadas para generar los SBOM,
escaneos y firmas criptográficas.

### Problema detectado

La descarga anónima inicialmente devolvió:

    unauthorized

Los paquetes publicados no permitían todavía
el acceso sin autenticación.

### Corrección implementada

Modificar la visibilidad de los tres paquetes a pública
y repetir las pruebas sin credenciales de Docker.

### Validación

- Descarga anónima de las tres imágenes.
- Coincidencia de los digests con los registrados
  por GitHub Actions.
- Publicación exitosa en GHCR.

### Evidencias

- [Pipeline de publicación](https://github.com/Facundo244/SecureNotes/actions/runs/47941119137)
- [Digests oficiales](../security/images/image-digests.txt)

## Registro 09 - Generación de SBOM y corrección de permisos

### Prompt resumido

Generar un inventario de componentes de software
para cada imagen publicada utilizando Syft,
sin ejecutar el escáner como root ni montar
el socket de Docker.

### Propuesta inicial de la IA

Ejecutar Syft dentro de un contenedor con:

- Usuario sin privilegios.
- Eliminación de capabilities.
- No new privileges.
- HOME configurado en /tmp.
- Análisis directo desde GHCR.
- Exportación en formato SPDX JSON.

### Problema detectado

La ejecución inicial no pudo crear los archivos
temporales necesarios para analizar las imágenes.

Errores obtenidos:

    mkdir /tmp/.cache: permission denied

    mkdir /tmp/stereoscope-113099483: permission denied

### Decisión humana

Rechazar la configuración inicial de ejecución.

No solucionar el problema mediante la ejecución
del escáner como root ni mediante el montaje
del socket de Docker.

### Corrección implementada

Incorporar un sistema de archivos temporal escribible
y mantener el sistema de archivos raíz de solo lectura.

Parámetros utilizados:

    --read-only
    --tmpfs /tmp:rw,nosuid,nodev,mode=1777
    -e HOME=/tmp
    -e TMPDIR=/tmp
    -e XDG_CACHE_HOME=/tmp/.cache

### Justificación

Permitir únicamente las operaciones de escritura
temporales necesarias para el funcionamiento del escáner,
manteniendo los controles de mínimo privilegio.

### Validación

- Syft 1.57.2.
- Formato SPDX 2.3 JSON.
- Tres inventarios generados correctamente.
- Validación de la estructura JSON.
- Análisis realizado directamente sobre los digests
  de las imágenes publicadas.

| Imagen | Registros de paquetes |
|---|---:|
| Frontend | 3 |
| API | 7 |
| Base de datos | 25 |

### Evidencias

- [SBOM Frontend](../security/sbom/frontend-spdx.json)
- [SBOM API](../security/sbom/api-spdx.json)
- [SBOM Base de datos](../security/sbom/database-spdx.json)

## Registro 10 - Firma criptográfica mediante Cosign

### Prompt resumido

Implementar la firma criptográfica de las tres imágenes
publicadas en GHCR sin almacenar claves privadas
en el repositorio.

### Respuesta de la IA

Utilizar Cosign Keyless mediante:

- GitHub Actions.
- OpenID Connect (OIDC).
- Sigstore.
- Certificados de corta duración.
- Registro de transparencia.
- Firma de referencias inmutables mediante digest.

### Decisión humana

Aceptar la implementación mediante un workflow
independiente de firma y verificación.

Otorgar permisos de escritura sobre paquetes y tokens
OIDC únicamente al job encargado de firmar las imágenes.

### Justificación

Evitar la administración de claves privadas persistentes
y permitir que terceros verifiquen la identidad
del workflow que realizó la firma.

### Validación

- Cosign 3.1.6.
- Tres imágenes firmadas correctamente.
- Verificación de la identidad del workflow.
- Verificación del emisor OIDC.
- Verificación independiente desde la máquina virtual.
- Evidencias de verificación almacenadas en formato JSON.

### Evidencias

- [Workflow de firma](../.github/workflows/sign-images.yml)
- [Ejecución exitosa](https://github.com/Facundo244/SecureNotes/actions/runs/47958942014)
- [Verificación Frontend](../security/signatures/frontend-verify.json)
- [Verificación API](../security/signatures/api-verify.json)
- [Verificación Base de datos](../security/signatures/database-verify.json)

## Registro 11 - Diagnóstico de errores de ejecución

### Prompt resumido

Diagnosticar un error de ejecución de las imágenes
publicadas en GHCR durante el despliegue con Docker Compose.

### Problema detectado

El contenedor Redis entró en un bucle de reinicios
con código de salida 255.

Error obtenido:

    exec /usr/local/bin/docker-entrypoint.sh: exec format error

La ejecución directa de BusyBox presentó el mismo error.

### Hipótesis inicial de la IA

- Arquitectura incompatible.
- Problemas en el intérprete del contenedor.
- Diferencias entre imágenes locales y publicadas.
- Posible problema en la construcción o almacenamiento.

### Validación de las hipótesis

Se comprobó manualmente que tanto la máquina virtual
como las imágenes declaraban una arquitectura compatible
con Linux AMD64.

Posteriormente, se extrajeron los ejecutables
de las imágenes sin iniciar los contenedores.

| Ejecutable | Imagen local | Extracción desde GHCR local |
|---|---:|---:|
| Frontend | 9,58 MB | 0 bytes |
| API | 14 MB | 0 bytes |
| BusyBox | 805 KB | 0 bytes |

### Investigación adicional

Se descargó directamente desde el registro la capa
correspondiente al Frontend, sin utilizar el almacenamiento
local de Docker.

Se verificó:

- Integridad SHA256 del manifiesto.
- Integridad SHA256 de la capa.
- Tamaño real del ejecutable: 9575116 bytes.
- Cabecera ELF válida: 7f454c46.

Esto permitió comprobar que el ejecutable del Frontend
almacenado en GHCR no estaba vacío.

También se detectaron advertencias relacionadas con
los montajes de OverlayFS y errores de desmontaje de capas.

### Decisión humana

No reconstruir las imágenes ni reemplazar sus digests.

No eliminar los volúmenes persistentes ni ejecutar
una limpieza general de Docker.

Realizar una recuperación selectiva de las imágenes
afectadas mediante su eliminación local y posterior descarga.

### Corrección implementada

- Detener únicamente los contenedores de SecureNotes.
- Eliminar las referencias locales de las imágenes afectadas.
- Descargar nuevamente las imágenes por digest.
- Verificar la ejecución de BusyBox.

### Validación

La ejecución de BusyBox devolvió correctamente:

    x86_64

Posteriormente, Kubernetes desplegó los cinco pods
de SecureNotes en estado Running y Ready,
sin reinicios durante la comprobación.

Se conservaron:

- Los digests originales.
- Los SBOM.
- Las firmas criptográficas.
- Los reportes de vulnerabilidades.
- Los volúmenes persistentes.

### Conclusión

La recuperación selectiva resolvió el problema observado.

La evidencia apunta a un problema de almacenamiento
o extracción local de Docker, aunque no se determinó
de forma concluyente su causa raíz.

Este incidente demuestra que los escaneos de seguridad
y las firmas criptográficas no sustituyen las pruebas
funcionales de las aplicaciones.

## Registro 12 - Auditoría final y documentación

### Prompt resumido

Preparar las evidencias finales de seguridad y verificar
que el repositorio pueda publicarse sin exponer secretos.

### Respuesta de la IA

- Escanear las imágenes definitivas mediante digest.
- Validar los reportes JSON.
- Documentar las firmas y los SBOM.
- Actualizar Docker Compose y Kubernetes.
- Generar un informe PDF de evidencias.
- Revisar los archivos versionados.
- Escanear el historial de Git mediante Gitleaks.
- Verificar el acceso público al repositorio.

### Decisión humana

Aceptar las recomendaciones después de verificar
los resultados obtenidos en el laboratorio.

Conservar las imágenes originales y utilizar
sus digests en los manifiestos de despliegue.

### Validación

| Control | Resultado |
|---|---|
| Trivy Frontend | 0 HIGH / 0 CRITICAL |
| Trivy API | 0 HIGH / 0 CRITICAL |
| Trivy Base de datos | 0 HIGH / 0 CRITICAL |
| Gitleaks | 0 secretos detectados |
| Historial analizado | 7 commits |
| Descarga pública de imágenes | Correcta |
| Acceso público al repositorio | Correcto |
| SBOM | 3 inventarios |
| Cosign | 3 firmas verificadas |

### Evidencias

- [Reportes definitivos](../security/reports/final/)
- [Informe PDF de seguridad](SecureNotes_Evidencias_de_seguridad.pdf)
- [Documentación del proyecto](../README.md)


## Registro 13 - Sandbox seguro de agente de IA

### Prompt resumido

Implementar un entorno aislado para ejecutar un agente
de inteligencia artificial en Kubernetes, sin privilegios,
sin acceso al socket de Docker y con restricciones de egreso.

### Respuesta de la IA

- Utilizar Ollama como servidor de inferencia local.
- Ejecutar el modelo Qwen 2.5 0.5B.
- Implementar el agente mediante Python.
- Aplicar Pod Security Restricted.
- Ejecutar los contenedores como usuario non-root.
- Restringir las conexiones mediante NetworkPolicies.
- Realizar pruebas de seguridad y aislamiento.

### Decisión humana

Modificar la propuesta inicial y conservar los controles
de seguridad establecidos.

Durante la primera inferencia, el modelo interpretó
incorrectamente el prompt y rechazó analizar el incidente.

Se simplificaron las instrucciones y se ejecutó nuevamente
el agente, obteniendo un diagnóstico coherente sin modificar
los permisos ni las restricciones de red.

### Validación

| Control | Resultado |
|---|---|
| Inferencia local | Correcta |
| Seguridad del contenedor | 8/8 PASS |
| Conectividad y aislamiento | 5/5 PASS |
| Prueba de control de red | 2/2 PASS |
| Pod Security Restricted | Correcto |
| Validación de manifiestos | Correcta |
| Reinstalación sobre entorno existente | Correcta |

### Evidencias

- [Documentación del sandbox](../bonus/ai-sandbox/README.md).
- [Inferencia inicial](../bonus/evidencias/inferencia-inicial.txt).
- [Inferencia corregida](../bonus/evidencias/inferencia.txt).
- [Seguridad del agente](../bonus/evidencias/seguridad-agente.txt).
- [Aislamiento de red](../bonus/evidencias/aislamiento-red.txt).
- [Prueba de control](../bonus/evidencias/control-red.txt).


## Conclusiones sobre el uso de inteligencia artificial

La inteligencia artificial fue utilizada como herramienta
de asistencia durante el desarrollo del proyecto.

Sus principales aportes fueron:

- Diseño de arquitectura.
- Generación de propuestas de configuración.
- Endurecimiento de contenedores.
- Automatización de controles DevSecOps.
- Diagnóstico de incidentes.
- Interpretación de reportes.
- Documentación técnica.

Las respuestas de la IA no fueron consideradas
automáticamente correctas.

Las configuraciones fueron revisadas y sometidas
a pruebas de seguridad y funcionamiento antes de
incorporarse al proyecto.

Durante el desarrollo se identificaron propuestas
incorrectas, especialmente relacionadas con permisos
de archivos y ejecución de herramientas en contenedores
sin privilegios.

Estas propuestas fueron corregidas sin deshabilitar
los controles de seguridad establecidos.

No se incluyeron contraseñas, claves privadas ni tokens
de acceso en esta bitácora.

La responsabilidad sobre las decisiones técnicas,
la implementación y la validación de los resultados
corresponde al autor del proyecto.
