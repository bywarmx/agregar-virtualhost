#!/usr/bin/env bash
set -euo pipefail

WEB_BASE="/var/www/html"
APACHE_AVAILABLE="/etc/apache2/sites-available"

usage() {
  cat <<'EOF'
Uso:
  sudo ./agregar_virtualhost.sh
  sudo ./agregar_virtualhost.sh <host> [directorio]

Ejemplos:
  sudo ./agregar_virtualhost.sh
  sudo ./agregar_virtualhost.sh archivos.ejemplo.com
  sudo ./agregar_virtualhost.sh app.midominio.com app
  sudo ./agregar_virtualhost.sh descargas.otrodominio.net sitios/descargas

Esto crea:
  Hostname: <host>
  DocumentRoot: /var/www/html/<directorio>
  VHost: /etc/apache2/sites-available/<host-normalizado>.conf

Despues agrega en Cloudflare Tunnel:
  <host> -> http://localhost:80
EOF
}

die() {
  echo "Error: $*" >&2
  exit 1
}

require_root() {
  if [[ "${EUID}" -ne 0 ]]; then
    die "ejecuta este script con sudo"
  fi
}

prompt_required() {
  local prompt="$1"
  local value=""

  while [[ -z "${value}" ]]; do
    read -r -p "${prompt}" value
    value="${value#"${value%%[![:space:]]*}"}"
    value="${value%"${value##*[![:space:]]}"}"
  done

  printf '%s' "${value}"
}

prompt_with_default() {
  local prompt="$1"
  local default_value="$2"
  local value=""

  read -r -p "${prompt} [${default_value}]: " value
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"

  if [[ -z "${value}" ]]; then
    value="${default_value}"
  fi

  printf '%s' "${value}"
}

normalize_hostname() {
  local hostname="$1"
  hostname="${hostname,,}"
  hostname="${hostname#http://}"
  hostname="${hostname#https://}"
  hostname="${hostname%%/*}"
  hostname="${hostname%.}"
  printf '%s' "${hostname}"
}

regex_escape() {
  printf '%s' "$1" | sed -e 's/[.[\*^$()+?{}|]/\\&/g' -e 's#/#\\/#g'
}

validate_hostname() {
  local hostname="$1"
  [[ "${hostname}" =~ ^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?(\.[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?)+$ ]] || \
    die "host invalido: ${hostname}"
}

validate_dir() {
  local dir="$1"
  [[ "${dir}" != /* ]] || die "el directorio debe ser relativo a ${WEB_BASE}"
  [[ "${dir}" != *".."* ]] || die "el directorio no puede contener '..'"
  [[ "${dir}" =~ ^[A-Za-z0-9._/-]+$ ]] || die "directorio invalido: ${dir}"
}

main() {
  if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
    usage
    exit 0
  fi

  if [[ $# -gt 2 ]]; then
    usage
    exit 1
  fi

  require_root

  local subdomain="${1:-}"
  local dir="${2:-}"

  if [[ -z "${subdomain}" ]]; then
    echo "Agregar nuevo VirtualHost Apache"
    echo
    subdomain="$(prompt_required "Dominio o subdominio completo: ")"
  fi

  local hostname
  hostname="$(normalize_hostname "${subdomain}")"

  validate_hostname "${hostname}"

  if [[ -z "${dir}" ]]; then
    local default_dir="${hostname%%.*}"
    dir="$(prompt_with_default "Directorio dentro de ${WEB_BASE}" "${default_dir}")"
  fi

  validate_dir "${dir}"

  local docroot="${WEB_BASE}/${dir}"
  local safe_name="${hostname//./-}"
  local conf_name="${safe_name}.conf"
  local conf_path="${APACHE_AVAILABLE}/${conf_name}"
  local rewrite_prefix
  rewrite_prefix="$(regex_escape "${dir}")"

  if [[ -e "${conf_path}" ]]; then
    die "ya existe ${conf_path}"
  fi

  mkdir -p "${docroot}"
  chown -R bywarrior:www-data "${docroot}"
  chmod -R 2775 "${docroot}"

  cat > "${conf_path}" <<EOF
<VirtualHost *:80>
    ServerName ${hostname}
    DocumentRoot ${docroot}

    RewriteEngine On
    RewriteRule ^/${rewrite_prefix}/?$ / [PT,L]
    RewriteRule ^/${rewrite_prefix}/(.*)$ /\$1 [PT,L]

    <Directory ${docroot}>
        Options Indexes FollowSymLinks
        AllowOverride All
        Require all granted
    </Directory>

    ErrorLog \${APACHE_LOG_DIR}/${safe_name}-error.log
    CustomLog \${APACHE_LOG_DIR}/${safe_name}-access.log combined
</VirtualHost>
EOF

  a2enmod rewrite autoindex >/dev/null
  a2ensite "${conf_name}" >/dev/null
  apache2ctl configtest
  systemctl reload apache2

  echo
  echo "VirtualHost creado:"
  echo "  Hostname:     ${hostname}"
  echo "  DocumentRoot: ${docroot}"
  echo "  Config:       ${conf_path}"
  echo
  echo "Verificacion local:"
  echo "  curl -I -H 'Host: ${hostname}' http://127.0.0.1/"
  echo
  echo "Pendiente en Cloudflare Tunnel:"
  echo "  ${hostname} -> http://localhost:80"
}

main "$@"
