#!/usr/bin/env bash
set -euo pipefail

# Variables de configuración del laboratorio
PROJECT_ID="prueba-docker-500521"
REGION="us-central1"
REPO="containers"
SERVICE="docker-cloud-run-lab"
IMAGE="${REGION}-docker.pkg.dev/${PROJECT_ID}/${REPO}/${SERVICE}:v1"

echo "=== 1. Configurando el proyecto activo ==="
gcloud config set project "${PROJECT_ID}"

echo "=== 2. Habilitando las APIs de Google Cloud ==="
gcloud services enable \
  run.googleapis.com \
  artifactregistry.googleapis.com \
  cloudbuild.googleapis.com

echo "=== 3. Verificando/Creando el repositorio en Artifact Registry ==="
if ! gcloud artifacts repositories describe "${REPO}" --location="${REGION}" >/dev/null 2>&1; then
  gcloud artifacts repositories create "${REPO}" \
    --repository-format=docker \
    --location="${REGION}" \
    --description="Repositorio Docker para laboratorio"
fi

echo "=== 4. Autenticando Docker con el registro ==="
gcloud auth configure-docker "${REGION}-docker.pkg.dev" -q

echo "=== 5. Construyendo la imagen desde la carpeta app ==="
cd app
docker build -t "${IMAGE}" .

echo "=== 6. Subiendo la imagen a Artifact Registry ==="
docker push "${IMAGE}"

echo "=== 7. Desplegando el servicio en Google Cloud Run ==="
gcloud run deploy "${SERVICE}" \
  --image "${IMAGE}" \
  --region "${REGION}" \
  --platform managed \
  --allow-unauthenticated \
  --port 8080

echo
echo "======================================================="
echo " 🎉 ¡Despliegue completado con éxito!"
echo "======================================================="
echo "Imagen en Artifact Registry: ${IMAGE}"
echo "Servicio en Cloud Run: ${SERVICE}"
echo "======================================================="