
# SecureNotes

Aplicación de gestión de notas desarrollada bajo principios de
Security by Design, DevSecOps y seguridad de contenedores.

Proyecto práctico de Docker & Kubernetes Security.

## Arquitectura

```mermaid
flowchart TD
    U[Usuario] --> F[Frontend - Go]
    F -->|HTTP 8080| A[REST API - Go]
    A -->|TCP 6379| D[Redis]
    D --> V[Volumen persistente]

    F -. Bloqueado .-> D
    D -. Bloqueado .-> A
```

## Stack tecnológico

| Componente | Tecnología |
|---|---|
| Frontend | Go, HTML, CSS, JavaScript |
| Backend | Go REST API |
| Base de datos | Redis |
| Contenedores | Docker |
| Orquestación local | Docker Compose |
| Orquestación Kubernetes | Kubernetes / Kind |
| Gestión de manifiestos | Kustomize |
| CI/CD | GitHub Actions |
| Escaneo de vulnerabilidades | Trivy |
| Detección de secretos | Gitleaks |
| Análisis de Dockerfiles | Hadolint |
| Análisis de Kubernetes | Kube-linter |
| Registro de imágenes | GHCR |
| SBOM | Syft |
| Firma de imágenes | Cosign Keyless |

## Estructura del repositorio

```text
SecureNotes/
├── .github/workflows/
├── frontend/
├── api/
├── database/
├── kubernetes/
├── scripts/
├── security/
│   ├── images/
│   ├── reports/
│   │   └── final/
│   ├── sbom/
│   └── signatures/
├── docs/
├── bonus/
├── docker-compose.yaml
├── .gitignore
└── README.md
```

## Controles de seguridad

### Docker

- Imágenes multi-stage.
- Imágenes scratch para Frontend y API.
- Imágenes base fijadas mediante SHA256.
- Imágenes de despliegue fijadas mediante digest SHA256.
- Ejecución como usuario non-root (UID 10001).
- Sistema de archivos raíz de solo lectura.
- Eliminación de todas las capacidades de Linux.
- Escalamiento de privilegios deshabilitado.
- Límites de CPU, memoria y procesos.
- Segmentación mediante redes internas.
- Credenciales externas al código fuente.

### Kubernetes

- Pod Security Standards: Restricted.
- NetworkPolicies con Default Deny.
- Seccomp RuntimeDefault.
- AllowPrivilegeEscalation deshabilitado.
- Montaje automático de tokens de Service Account deshabilitado.
- Liveness, Readiness y Startup Probes.
- Pod Anti-Affinity.
- Dos réplicas de Frontend.
- Dos réplicas de API.
- StatefulSet para Redis.
- PersistentVolumeClaim.
- Secrets generados fuera del repositorio.
- Despliegue mediante Kustomize.

### Redis

- Autenticación obligatoria.
- Access Control Lists (ACL).
- Restricción de comandos y claves accesibles.
- Sin exposición directa al exterior.
- Persistencia mediante AOF.
- Ejecución non-root.

## Imágenes publicadas

Las imágenes se encuentran publicadas en GitHub Container Registry
y pueden descargarse sin autenticación.

| Componente | Imagen | Versión |
|---|---|---|
| Frontend | ghcr.io/facundo244/securenotes-frontend | 0.1.0 |
| API | ghcr.io/facundo244/securenotes-api | 0.1.0 |
| Base de datos | ghcr.io/facundo244/securenotes-database | 0.1.0 |

### Digests SHA256

**Frontend**

```text
ghcr.io/facundo244/securenotes-frontend@sha256:7376a5a994c16e580fe14c8912aabe794925815e6de2df79eb3b82690d3c5ae3
```

**API**

```text
ghcr.io/facundo244/securenotes-api@sha256:86521fd92b10c8de87832a16a51cb4cb3101856fad6c4bef6b55a41402759371
```

**Base de datos**

```text
ghcr.io/facundo244/securenotes-database@sha256:2ca55d7e61913c434b267195cb08b09f4f320e1d7dc6e21824871f2eb6b415bf
```

Los despliegues utilizan referencias inmutables por digest para
garantizar el uso de las mismas imágenes escaneadas y firmadas.

[Referencias oficiales de las imágenes](security/images/image-digests.txt)

## Despliegue con Docker Compose

### Requisitos

- Docker.
- Docker Compose.
- OpenSSL.
- Git.
- Arquitectura Linux AMD64.

### Clonar el repositorio

```bash
git clone https://github.com/Facundo244/SecureNotes.git

cd SecureNotes
```

### Generar credenciales locales

```bash
bash scripts/generate-secrets.sh
```

Las credenciales se almacenan localmente en `secrets/`.
Este directorio se encuentra excluido de Git.

### Descargar e iniciar la aplicación

```bash
docker compose pull

docker compose up -d --no-build
```

No es necesario construir las imágenes localmente.

### Verificar contenedores

```bash
docker compose ps
```

### Verificar funcionamiento

```bash
curl -fsS http://localhost:8080/healthz

curl -fsS http://localhost:8080/api/notes
```

Acceso local:

http://localhost:8080

### Detener la aplicación

```bash
docker compose down
```

Los datos persisten mientras no se elimine el volumen.

## Despliegue en Kubernetes

### Requisitos

- Docker.
- Kubernetes.
- kubectl.
- Kind.
- StorageClass standard.
- CNI compatible con NetworkPolicies.
- Conectividad hacia GHCR.
- Arquitectura Linux AMD64.

### Crear un clúster local

```bash
kind create cluster --name kubelabs
```

O utilizar un clúster existente compatible.

Las imágenes se descargan directamente desde GHCR.
No es necesario construirlas ni cargarlas manualmente en Kind.

### Generar los Secrets

```bash
bash scripts/generate-secrets.sh

kubectl apply -f kubernetes/00-namespace.yaml

kubectl create secret generic redis-password \
  -n securenotes \
  --from-file=redis_password=secrets/redis_password

kubectl create secret generic redis-acl \
  -n securenotes \
  --from-file=redis_acl=secrets/redis_acl
```

### Desplegar la aplicación

```bash
kubectl apply -k kubernetes/
```

### Verificar los despliegues

```bash
kubectl rollout status statefulset/database \
  -n securenotes

kubectl rollout status deployment/api \
  -n securenotes

kubectl rollout status deployment/frontend \
  -n securenotes
```

### Verificar los recursos

```bash
kubectl get pods,svc,pvc,networkpolicies \
  -n securenotes
```

### Verificar las imágenes utilizadas

```bash
kubectl get pods -n securenotes \
  -o custom-columns='POD:.metadata.name,IMAGEN:.spec.containers[*].image,DIGEST:.status.containerStatuses[*].imageID'
```

### Acceder a la aplicación

```bash
kubectl port-forward \
  -n securenotes \
  svc/frontend 18080:8080
```

http://localhost:18080

## Segmentación de red

| Origen | Destino | Política | Resultado |
|---|---|---|---|
| Frontend | API | ALLOW | Correcto |
| Frontend | Redis | DENY | Correcto |
| API | Redis | ALLOW | Correcto |
| Redis | API | DENY | Correcto |

Las conexiones bloqueadas fueron verificadas mediante
pruebas de conectividad utilizando contenedores efímeros.

## Resultados de seguridad

| Herramienta | Resultado |
|---|---|
| Trivy - Frontend | 0 HIGH / 0 CRITICAL |
| Trivy - API | 0 HIGH / 0 CRITICAL |
| Trivy - Database | 0 HIGH / 0 CRITICAL |
| Gitleaks | Sin secretos detectados |
| Hadolint | 3 Dockerfiles aprobados |
| Kube-linter | Sin errores detectados |
| Pod Security Restricted | Correcto |
| NetworkPolicies | 4/4 pruebas correctas |
| Persistencia Redis | Correcto |
| Syft | 3 SBOM generados |
| Cosign | 3 imágenes firmadas y verificadas |

Resultados obtenidos el 7 de diciembre de 2026,
en horario argentino.

Las imágenes definitivas fueron escaneadas directamente desde
GHCR utilizando sus respectivos digests SHA256.

Los resultados de vulnerabilidades dependen de la imagen
analizada y de la base de vulnerabilidades del escáner.

## Pipeline DevSecOps

El workflow de GitHub Actions ejecuta:

1. Detección de secretos mediante Gitleaks.
2. Análisis de Dockerfiles mediante Hadolint.
3. Análisis de manifiestos mediante Kube-linter.
4. Construcción de las tres imágenes Docker.
5. Escaneo de vulnerabilidades mediante Trivy.
6. Security Gate para vulnerabilidades HIGH y CRITICAL.
7. Publicación de reportes JSON como artifacts.
8. Publicación de imágenes aprobadas en GHCR.

El pipeline falla si se detectan vulnerabilidades
HIGH o CRITICAL.

La publicación de imágenes se realiza mediante ejecución
manual del workflow desde la rama `main`.

### Workflow

[Pipeline DevSecOps](.github/workflows/devsecops.yml)

### Ejecuciones

| Ejecución | Resultado |
|---|---|
| [Pipeline exitoso](https://github.com/Facundo244/SecureNotes/actions/runs/47934332083) | Aprobado |
| [Security Gate fallido](https://github.com/Facundo244/SecureNotes/actions/runs/47939282394) | Bloqueado correctamente |
| [Publicación en GHCR](https://github.com/Facundo244/SecureNotes/actions/runs/47941119137) | Aprobado |

La ejecución fallida fue realizada intencionalmente en una
rama de pruebas, eliminando temporalmente una corrección
de seguridad de Redis para validar el Security Gate.

## SBOM

Los inventarios de componentes de software fueron generados
mediante Syft 1.57.2 en formato SPDX 2.3 JSON.

| Imagen | Registros de paquetes | Reporte |
|---|---:|---|
| Frontend | 3 | [SBOM Frontend](security/sbom/frontend-spdx.json) |
| API | 7 | [SBOM API](security/sbom/api-spdx.json) |
| Base de datos | 25 | [SBOM Database](security/sbom/database-spdx.json) |

Los SBOM fueron generados directamente sobre las imágenes
publicadas mediante sus digests.

## Firma y verificación de imágenes

Las tres imágenes fueron firmadas mediante Cosign 3.1.6,
utilizando el mecanismo Keyless de Sigstore y la identidad
OIDC de GitHub Actions.

No se almacenan claves privadas de firma en el repositorio.

### Workflow de firma

- [Workflow Cosign](.github/workflows/sign-images.yml)
- [Ejecución exitosa](https://github.com/Facundo244/SecureNotes/actions/runs/47958942014)

### Verificación de firmas

Con Cosign instalado, ejecutar:

```bash
while IFS= read -r imagen; do
  cosign verify \
    --certificate-identity \
    "https://github.com/Facundo244/SecureNotes/.github/workflows/sign-images.yml@refs/heads/main" \
    --certificate-oidc-issuer \
    "https://token.actions.githubusercontent.com" \
    "$imagen" || exit 1
done < security/images/image-digests.txt
```

Las firmas fueron verificadas tanto desde GitHub Actions
como de forma independiente desde el laboratorio local.

## Evidencias de seguridad

### Reportes definitivos de vulnerabilidades

- [Trivy Frontend](security/reports/final/frontend-trivy.json)
- [Trivy API](security/reports/final/api-trivy.json)
- [Trivy Database](security/reports/final/database-trivy.json)

### Verificación de firmas

- [Cosign Frontend](security/signatures/frontend-verify.json)
- [Cosign API](security/signatures/api-verify.json)
- [Cosign Database](security/signatures/database-verify.json)

### Inventarios de componentes

- [Directorio SBOM](security/sbom/)

### Referencias de imágenes

- [Digests SHA256](security/images/image-digests.txt)

### Bitácora de inteligencia artificial

- [Registro de uso de inteligencia artificial](docs/AI-LOG.md)

## Limitaciones del laboratorio

- Kubernetes ejecutado sobre un único nodo Kind.
- Anti-affinity configurada como preferencia.
- Redis desplegado con una única réplica.
- Almacenamiento local sin alta disponibilidad.
- El directorio raíz del volumen local presenta permisos
  777 debido a su aprovisionamiento.
- Aplicación demostrativa sin autenticación de usuarios finales.
- Acceso local mediante HTTP, sin terminación TLS.
- Imágenes destinadas a la arquitectura Linux AMD64.
- Los escaneos no garantizan la ausencia de todas las vulnerabilidades.
- No destinado a exposición pública en producción.


## Bonus — Sandbox seguro de agente de IA

Se implementó un entorno independiente de inteligencia artificial
sobre Kubernetes utilizando Ollama, Qwen 2.5 0.5B y Python.

El agente funciona mediante inferencia local, sin privilegios,
sin acceso al socket de Docker, sin token de Service Account
y con restricciones de egreso mediante NetworkPolicies.

Se realizaron 15 comprobaciones exitosas de seguridad,
conectividad y aislamiento.

- [Documentación e instalación](bonus/ai-sandbox/README.md).
- [Manifiestos de Kubernetes](bonus/ai-sandbox/).
- [Evidencias de seguridad](bonus/evidencias/).



## Autor

Facundo Joel Morcillo

DevOps | Platform Engineering | DevSecOps
