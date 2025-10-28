#!/bin/bash

# Script to gather all logs and status for objects in a Kubernetes namespace

set -e

NAMESPACE="${1}"

if [ -z "$NAMESPACE" ]; then
    echo "Usage: $0 <namespace>"
    exit 1
fi

OUTPUT_DIR="namespace-${NAMESPACE}-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$OUTPUT_DIR"

echo "Collecting information for namespace: $NAMESPACE"
echo "Output directory: $OUTPUT_DIR"

# Get all resource types in the namespace
echo "Getting all resources..."
kubectl get all -n "$NAMESPACE" -o wide > "$OUTPUT_DIR/all-resources.txt" 2>&1

# Get detailed descriptions of all resources
echo "Getting resource descriptions..."
kubectl describe all -n "$NAMESPACE" > "$OUTPUT_DIR/all-descriptions.txt" 2>&1

# Get events
echo "Getting events..."
kubectl get events -n "$NAMESPACE" --sort-by='.lastTimestamp' > "$OUTPUT_DIR/events.txt" 2>&1

# Get pod logs
echo "Getting pod logs..."
PODS=$(kubectl get pods -n "$NAMESPACE" -o jsonpath='{.items[*].metadata.name}' 2>/dev/null || echo "")
if [ -n "$PODS" ]; then
    mkdir -p "$OUTPUT_DIR/logs"
    for POD in $PODS; do
        echo "  - $POD"
        kubectl logs "$POD" -n "$NAMESPACE" --all-containers=true --prefix=true > "$OUTPUT_DIR/logs/${POD}.log" 2>&1 || echo "Failed to get logs for $POD" > "$OUTPUT_DIR/logs/${POD}.log"
        
        # Get previous logs if pod has restarted
        kubectl logs "$POD" -n "$NAMESPACE" --previous --all-containers=true --prefix=true > "$OUTPUT_DIR/logs/${POD}-previous.log" 2>&1 || rm -f "$OUTPUT_DIR/logs/${POD}-previous.log"
    done
fi

# Get ConfigMaps
echo "Getting ConfigMaps..."
kubectl get configmaps -n "$NAMESPACE" -o yaml > "$OUTPUT_DIR/configmaps.yaml" 2>&1

# Get Secrets (names only, not values)
echo "Getting Secrets..."
kubectl get secrets -n "$NAMESPACE" > "$OUTPUT_DIR/secrets.txt" 2>&1

# Get PersistentVolumeClaims
echo "Getting PVCs..."
kubectl get pvc -n "$NAMESPACE" -o wide > "$OUTPUT_DIR/pvcs.txt" 2>&1
kubectl describe pvc -n "$NAMESPACE" > "$OUTPUT_DIR/pvcs-describe.txt" 2>&1

# Get Services
echo "Getting Services..."
kubectl get svc -n "$NAMESPACE" -o wide > "$OUTPUT_DIR/services.txt" 2>&1

# Get Ingresses
echo "Getting Ingresses..."
kubectl get ingress -n "$NAMESPACE" -o wide > "$OUTPUT_DIR/ingresses.txt" 2>&1 || echo "No ingresses or not supported" > "$OUTPUT_DIR/ingresses.txt"

# Get all resource YAMLs
echo "Getting all resource YAMLs..."
kubectl get all -n "$NAMESPACE" -o yaml > "$OUTPUT_DIR/all-resources.yaml" 2>&1

echo ""
echo "Done! All information collected in: $OUTPUT_DIR"
echo "Summary:"
echo "  - all-resources.txt: List of all resources"
echo "  - all-descriptions.txt: Detailed descriptions"
echo "  - events.txt: Namespace events"
echo "  - logs/: Pod logs"
echo "  - *.yaml: Resource definitions"
