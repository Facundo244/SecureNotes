#!/usr/bin/env bash
set -euo pipefail

NS=securenotes-ai-control

kubectl create namespace "$NS"

# Eliminar solamente el namespace temporal creado por esta prueba.
trap 'kubectl delete namespace "$NS" --wait=false' EXIT

kubectl label namespace "$NS" \
  pod-security.kubernetes.io/enforce=restricted

for POD in control-origen control-destino; do
  kubectl apply -f - <<YAML
apiVersion: v1
kind: Pod
metadata:
  name: $POD
  namespace: $NS
spec:
  automountServiceAccountToken: false
  securityContext:
    runAsNonRoot: true
    runAsUser: 10001
    runAsGroup: 10001
    seccompProfile:
      type: RuntimeDefault
  containers:
    - name: python
      image: docker.io/library/python@sha256:9ef1a599f863231c3d91e941389bfdc4a2d6070557243d54df1a4e57015b960e
      command: ["python", "-m", "http.server", "8080", "--directory", "/tmp"]
      securityContext:
        privileged: false
        allowPrivilegeEscalation: false
        readOnlyRootFilesystem: true
        capabilities:
          drop: ["ALL"]
      resources:
        requests:
          cpu: 25m
          memory: 16Mi
        limits:
          cpu: 100m
          memory: 64Mi
      readinessProbe:
        tcpSocket:
          port: 8080
YAML
done

kubectl wait -n "$NS" \
  --for=condition=Ready pod --all --timeout=120s

DESTINO=$(kubectl get pod control-destino \
  -n "$NS" -o jsonpath='{.status.podIP}')

echo "Prueba de conectividad de referencia"

kubectl exec -n "$NS" control-origen -- \
  python -c '
import socket
import sys
with socket.create_connection((sys.argv[1], 8080), timeout=5):
    print("[PASS] Destino accesible desde namespace de control")
' "$DESTINO"

echo "Prueba de aislamiento del agente"

kubectl exec -n securenotes-ai deployment/ai-agent -- \
  python -c '
import socket
import sys
try:
    with socket.create_connection((sys.argv[1], 8080), timeout=5):
        print("[FAIL] El agente pudo conectarse al destino")
        sys.exit(1)
except TimeoutError:
    print("[PASS] Destino bloqueado desde el agente")
' "$DESTINO"

echo "Prueba de control finalizada correctamente"
