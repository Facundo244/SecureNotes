#!/usr/bin/env bash
set -euo pipefail

DIRECTORIO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NS=securenotes-ai

echo "Creando namespace y politicas de seguridad"

kubectl apply -f "$DIRECTORIO/00-namespace.yaml"
kubectl apply -f "$DIRECTORIO/04-networkpolicies.yaml"
kubectl apply -f "$DIRECTORIO/01-ollama.yaml"

kubectl rollout status deployment/ollama \
  -n "$NS" --timeout=600s

# Descargar el modelo solamente si no esta disponible.
if ! kubectl exec -n "$NS" deployment/ollama -- \
  ollama list | awk '{print $1}' | grep -Fxq 'qwen2.5:0.5b'; then

  echo "Habilitando temporalmente el egreso de Ollama"

  kubectl create -f - <<YAML
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: descarga-temporal-modelo
  namespace: $NS
spec:
  podSelector:
    matchLabels:
      app: ollama
  policyTypes:
    - Egress
  egress:
    - {}
YAML

  trap 'kubectl delete networkpolicy descarga-temporal-modelo -n "$NS" --ignore-not-found' EXIT

  kubectl exec -n "$NS" deployment/ollama -- \
    ollama pull qwen2.5:0.5b

  kubectl delete networkpolicy descarga-temporal-modelo -n "$NS"

  trap - EXIT
fi

echo "Desplegando el agente aislado"

kubectl apply -k "$DIRECTORIO"

kubectl rollout status deployment/ai-agent \
  -n "$NS" --timeout=180s

echo "Instalacion finalizada"
echo "El egreso de Ollama permanece restringido"

kubectl get pods,networkpolicies -n "$NS"
