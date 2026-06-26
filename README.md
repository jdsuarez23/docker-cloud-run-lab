# Laboratorio de Contenedores: Docker & Google Cloud Run

Este proyecto contiene un laboratorio práctico completo diseñado para aprender a empaquetar aplicaciones utilizando **Docker Engine**, administrar repositorios empresariales en **Google Artifact Registry** y desplegar microservicios serverless en **Google Cloud Run**.

Adicionalmente, este repositorio sirve como bitácora de aprendizaje, documentando los desafíos de red, conflictos de puertos y gestión de identidades en la nube comunes al desarrollar desde un entorno local (Windows PowerShell) hacia la nube de Google Cloud.

## 🏗️ Arquitectura de Despliegue

1. **Desarrollo Local:** Aplicación Node.js/Express construida en un contenedor ligero sobre Alpine Linux.
2. **Registro en la Nube:** Almacenamiento seguro del artefacto compilado en un repositorio privado en la región `us-central1`.
3. **Cómputo Serverless:** Despliegue elástico gestionado por Google Cloud Run con asignación de URL pública segura (HTTPS).

## 📁 Estructura del Proyecto

Asegúrate de mantener los archivos organizados bajo la siguiente jerarquía de directorios antes de iniciar la automatización:

```text
docker-cloud-run-lab/
├── README.md
├── deploy.sh
└── app/
    ├── package.json
    ├── index.js
    └── Dockerfile

🛠️ Componentes de la Aplicación
1. package.json (app/package.json)
Define las dependencias base de Node.js y los scripts de ejecución.

JSON
{
  "name": "docker-cloud-run-lab",
  "version": "1.0.0",
  "description": "Laboratorio de Docker + Google Cloud Run",
  "main": "index.js",
  "scripts": {
    "start": "node index.js"
  },
  "dependencies": {
    "express": "^4.19.2"
  }
}

2. Código del Servidor (app/index.js)
Un microservicio Express con endpoints funcionales y de chequeo de salud (Health Check).

JavaScript
const express = require("express");
const app = express();
const port = process.env.PORT || 8080;

app.get("/", (req, res) => {
  res.status(200).send("Hola, contenedor en Cloud Run funcionando correctamente.");
});

app.get("/health", (req, res) => {
  res.status(200).json({ status: "ok" });
});

app.listen(port, () => {
  console.log(`Servidor escuchando en el puerto ${port}`);
});


3. Dockerfile Receta de Compilación (app/Dockerfile)
Estructurado bajo buenas prácticas utilizando una imagen base Alpine de Node para minimizar el tamaño del contenedor final y mitigar vectores de vulnerabilidad.

Dockerfile
FROM node:20-alpine
WORKDIR /usr/src/app
COPY package.json ./
RUN npm install --omit=dev
COPY index.js ./
ENV PORT=8080
EXPOSE 8080
CMD ["npm", "start"]


🚀 Despliegue Automatizado (deploy.sh)
Este script en Bash realiza de forma automática la autenticación de entornos, habilitación de microservicios de infraestructura en GCP, compilación de la imagen local, carga (push) hacia Artifact Registry y lanzamiento en Cloud Run.

El script cuenta con el Project ID configurado para el entorno de pruebas de este laboratorio: prueba-docker-500521.

Bash
#!/usr/bin/env bash
set -euo pipefail

# Variables de configuración global
PROJECT_ID="prueba-docker-500521"
REGION="us-central1"
REPO="my-docker-repo"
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

echo "======================================================="
echo " 🎉 ¡Despliegue completado con éxito!"
echo "======================================================="
Para ejecutar el script desde la raíz del proyecto, asigna permisos e inicialízalo:

Bash
chmod +x deploy.sh
./deploy.sh


🔍 Bitácora de Errores y Solución de Problemas (Troubleshooting)
Durante el desarrollo de este laboratorio se documentaron los siguientes bloqueos típicos de infraestructura y entornos híbridos (Windows/GCP) junto con sus soluciones definitivas:

1. Error de Red: TLS handshake timeout / failed to authorize
Síntoma: Al ejecutar un comando pull público como docker pull nginx:latest desde PowerShell, la descarga se cancela o interrumpe abruptamente con fallas de negociación de certificados TLS.

Causa: Interferencia de proxies de red, uso de VPNs activas, desincronización horaria del reloj de la máquina local o saturación de resolución de nombres por parte de las DNS por defecto de tu proveedor de internet.

Solución: 1. Desactiva temporalmente cualquier VPN en tu equipo Windows.
2. Sincroniza la hora del sistema en la barra de tareas de Windows.
3. Modifica el archivo de configuración del motor de Docker (Docker Engine) desde el panel gráfico de Docker Desktop agregando servidores DNS públicos de confianza (Google/Cloudflare):

JSON
{
  "dns": ["8.8.8.8", "1.1.1.1"]
}
Reinicia la terminal y los servicios asociados a la máquina virtual WSL (wsl --shutdown).

2. Error de Red Local: Bind for 0.0.0.0:8080 failed: port is already allocated
Síntoma: Docker interrumpe el arranque de tu contenedor local indicando que el puerto local 8080 ya se encuentra asignado.

Causa: El puerto seleccionado de tu computadora real está siendo utilizado por otro proceso activo (como un contenedor Nginx previo o un servidor Node local).

Solución Rápida: Cambia el mapeo del puerto de tu computadora física en la bandera del comando Docker a un puerto disponible como el 8081, manteniendo intacto el puerto interno del contenedor:

Bash
docker run --rm -d -p 8081:8080 mi-app:0.1
Solución Detective (Liberar puerto): Identifica qué proceso está reteniendo el puerto en tu sistema operativo desde PowerShell ejecutando:

PowerShell
netstat -ano | findstr :8080
Stop-Process -Id <NUMERO_PID_DETECTADO> -Force
3. Error de Comandos: The project property must be set to a valid project ID, not the project name [DOCKER_ID]
Síntoma: gcloud config set project DOCKER_ID devuelve un error de argumento inválido.

Causa: Se introdujo literalmente un marcador de posición de texto genérico (DOCKER_ID o PROJECT_ID) en lugar de utilizar el identificador único real del proyecto registrado por Google Cloud.

Solución: Ejecuta primero el listado oficial de tus proyectos para copiar el identificador correcto de la columna correspondiente:

Bash
gcloud projects list
gcloud config set project prueba-docker-500521
4. Error de Nube: UREQ_PROJECT_BILLING_NOT_FOUND
Síntoma: Al intentar activar servicios a través de la CLI de gcloud services enable, Google Cloud frena el proceso e indica que no se encuentra una cuenta de cobros asociada.

Causa: Ciertos servicios del catálogo de Google Cloud (como Cloud Build o Cloud Run) demandan la vinculación obligatoria de un método de facturación (Billing Account) activo para prevenir abusos, incluso si el consumo se mantendrá dentro de la capa gratuita (Free Tier).

Solución: Abre el navegador en la consola de administración de Google Cloud, accede al módulo lateral Facturación (Billing) de tu proyecto activo prueba-docker-500521, y haz clic sobre la opción Vincular una cuenta de facturación o activa el beneficio de créditos para pruebas gratuitas.

5. Error de Contexto: Error response from daemon: No such image: mi-app:0.1
Síntoma: Al ejecutar un re-etiquetado (docker tag) en la consola integrada de Google Cloud Shell, el sistema falla aduciendo que la imagen no existe.

Causa: Confusión de contextos de ejecución de red (Local Machine vs Cloud Shell). Compilaste la imagen en el almacenamiento local de tu computadora física ASUS vía PowerShell, por lo cual la máquina virtual efímera e independiente de Cloud Shell no tiene forma física de acceder a esa imagen local en sus propios discos.

Solución Local: Debes ejecutar el etiquetado e inicio de carga (docker tag y docker push) directamente desde la misma PowerShell de tu PC local, asegurándote de haber inicializado el inicio de sesión en tu máquina física con:

PowerShell
gcloud auth login
gcloud config set project prueba-docker-500521
gcloud auth configure-docker us-central1-docker.pkg.dev