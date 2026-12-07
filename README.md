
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
    D --> V[Persistent Volume]

    F -. Bloqueado .-> D
    D -. Bloqueado .-> A
```

## Stack tecnológico

| Componente | Tecnología |
|---|---|
| Frontend | Go, HTML, CSS, JavaScript |
| Backend | Go REST API |
| Database | Redis |
| Contenedores | Docker |
| Orquestación local | Docker Compose |
| Orquestación Kubernetes | Kubernetes / Kind |
| Gestión de manifiestos | Kustomize |
| CI/CD | GitHub Actions |
| Vulnerability Scanning | Trivy |
| Secret Scanning | Gitleaks |
| Dockerfile Linting | Hadolint |
| Kubernetes Linting | Kube-linter |
| Container Registry | GHCR (pendiente) |
| SBOM | Syft (pendiente) |
| Image Signing | Cosign (pendiente) |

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
│   ├── reports/
│   └── sbom/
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
- Ejecución como usuario non-root (UID 10001).
- Root filesystem de solo lectura.
- Eliminación de Linux capabilities.
- No new privileges.
- Límites de CPU y memoria.
- Segmentación mediante redes internas.
- Credenciales externas al código fuente.

### Kubernetes

- Pod Security Standards: Restricted.
- NetworkPolicies con Default Deny.
- Seccomp RuntimeDefault.
- AllowPrivilegeEscalation deshabilitado.
- Service Account Token automount deshabilitado.
- Liveness, Readiness y Startup Probes.
- Pod Anti-Affinity.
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

## Despliegue con Docker Compose

### Requisitos

- Docker.
- Docker Compose.
- OpenSSL.

### Generar credenciales locales

```bash
bash scripts/generate-secrets.sh
```

Las credenciales se almacenan localmente en secrets/.
Este directorio se encuentra excluido de Git.

### Construir e iniciar la aplicación

```bash
docker compose up -d --build
```

### Verificar contenedores

```bash
docker compose ps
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

### Crear un cluster local

```bash
kind create cluster --name kubelabs
```

O utilizar un cluster existente compatible.

### Construir las imágenes

```bash
docker compose build
```

### Cargar las imágenes en Kind

```bash
kind load docker-image \
  securenotes/frontend:0.1.0 \
  securenotes/api:0.1.0 \
  securenotes/database:0.1.0 \
  --name kubelabs
```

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

### Verificar los recursos

```bash
kubectl get pods,svc,pvc,networkpolicies \
  -n securenotes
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
| Frontend | API | ALLOW | PASS |
| Frontend | Redis | DENY | PASS |
| API | Redis | ALLOW | PASS |
| Redis | API | DENY | PASS |

Las conexiones bloqueadas fueron verificadas mediante
pruebas de conectividad utilizando contenedores efímeros.

## Resultados de seguridad locales

| Herramienta | Resultado |
|---|---|
| Trivy - Frontend | 0 HIGH / 0 CRITICAL |
| Trivy - API | 0 HIGH / 0 CRITICAL |
| Trivy - Database | 0 HIGH / 0 CRITICAL |
| Gitleaks | Sin secretos detectados |
| Hadolint | 3 Dockerfiles aprobados |
| Kube-linter | Sin errores detectados |
| Pod Security Restricted | PASS |
| NetworkPolicies | 4/4 PASS |
| Persistencia Redis | PASS |

Resultados obtenidos el 7 de diciembre de 2026.

Los resultados de vulnerabilidades dependen de la imagen
analizada y de la base de vulnerabilidades del escáner.

## Pipeline DevSecOps

El workflow de GitHub Actions está diseñado para ejecutar:

1. Gitleaks.
2. Hadolint.
3. Kube-linter.
4. Docker Build.
5. Trivy Vulnerability Scanning.
6. Security Gate para HIGH y CRITICAL.
7. Publicación de reportes JSON como artifacts.

El pipeline falla si se detectan vulnerabilidades
HIGH o CRITICAL.

Workflow:

.github/workflows/devsecops.yml

Estado: configurado, pendiente de validación en GitHub Actions.

## Evidencias de seguridad

Los reportes locales de vulnerabilidades se encuentran en:

security/reports/

Los reportes definitivos del pipeline estarán disponibles
como artifacts de GitHub Actions.

## Limitaciones del laboratorio

- Kubernetes ejecutado sobre un único nodo Kind.
- Anti-affinity configurada como preferencia.
- Almacenamiento local sin alta disponibilidad.
- El directorio raíz del volumen local presenta permisos
  777 debido a su aprovisionamiento.
- Aplicación demostrativa sin autenticación de usuarios finales.
- Acceso local mediante HTTP, sin terminación TLS.
- No destinado a exposición pública en producción.

## Roadmap

- [x] Aplicación funcional.
- [x] Docker Hardening.
- [x] Docker Compose.
- [x] Kubernetes Hardening.
- [x] NetworkPolicies.
- [x] Vulnerability Scanning.
- [x] Secret Scanning local.
- [x] Dockerfile Linting.
- [x] Kubernetes Linting.
- [ ] Validación de GitHub Actions.
- [ ] Publicación de imágenes en GHCR.
- [ ] Generación de SBOM.
- [ ] Firma y verificación con Cosign.
- [ ] Evidencia de Security Gate fallido.
- [ ] Bitácora de inteligencia artificial.
- [ ] Sandbox de agente IA.

## Autor

Facundo Joel Morcillo

DevOps | Platform Engineering | DevSecOps
