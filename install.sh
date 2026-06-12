#!/usr/bin/env bash
# Script de instalación para agregar_virtualhost.sh
set -euo pipefail

# Asegurar que se ejecuta como root
if [[ "${EUID}" -ne 0 ]]; then
  echo "Error: Este script de instalación debe ejecutarse como root (con sudo)." >&2
  exit 1
fi

INSTALL_DIR="/usr/local/bin"
BINARY_NAME="agregar_virtualhost"
SCRIPT_NAME="agregar_virtualhost.sh"

echo "=== Instalando agregar_virtualhost ==="

# Si el script ya está en el directorio actual (instalación local/git)
if [[ -f "${SCRIPT_NAME}" ]]; then
  echo "Copiando script local a ${INSTALL_DIR}/${BINARY_NAME}..."
  cp "${SCRIPT_NAME}" "${INSTALL_DIR}/${BINARY_NAME}"
else
  # Si se ejecuta directamente vía curl desde internet
  echo "Descargando agregar_virtualhost.sh desde GitHub..."
  curl -sSL "https://raw.githubusercontent.com/bywarmx/agregar-virtualhost/main/agregar_virtualhost.sh" -o "${INSTALL_DIR}/${BINARY_NAME}"
fi

# Dar permisos de ejecución
chmod +x "${INSTALL_DIR}/${BINARY_NAME}"

echo "=== Instalación completada con éxito ==="
echo "Ahora puedes ejecutarlo usando: sudo ${BINARY_NAME}"
