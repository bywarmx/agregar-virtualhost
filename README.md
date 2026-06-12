# 🚀 Agregar VirtualHost (Apache + Cloudflare Tunnel)

Un script automatizado en Bash para configurar de manera rápida, segura y estandarizada VirtualHosts en servidores Apache locales, integrando directivas de reescritura de URL y preparando la integración para túneles como Cloudflare Tunnel.

---

## ✨ Características

- **Validación robusta:** Comprobación de privilegios de administrador, hostnames válidos y rutas de directorios seguras.
- **Normalización automática:** Convierte nombres de dominio a minúsculas, elimina prefijos `http://` / `https://` y barras finales.
- **Configuración de Apache modular:** 
  - Crea el archivo `.conf` en `/etc/apache2/sites-available/`.
  - Estructura y asigna permisos óptimos (`2775`) al directorio raíz del proyecto (`DocumentRoot`) asignando los dueños apropiados (`bywarrior:www-data`).
  - Habilita de manera automática los módulos necesarios de Apache (`rewrite`, `autoindex`).
  - Realiza un test de configuración (`apache2ctl configtest`) antes de recargar Apache para evitar caídas del servicio.
- **Reglas de Reescritura Incorporadas:** Configura reglas de Apache Rewrite por defecto para mapear subdirectorios a la raíz, ideales para integraciones detrás de proxies reversos.
- **Integración Simplificada:** Muestra instrucciones inmediatas para probar localmente y realizar la configuración del Hostname en Cloudflare Tunnel.

---

## 📋 Requisitos Previos

Este script requiere que tu sistema cuente con:
- **Sistema Operativo:** Ubuntu/Debian o derivados con Apache2 instalado.
- **Servicio Web:** Apache2 (`apache2`).
- Privilegios de administrador (`sudo`).

---

## 🛠️ Métodos de Instalación

Puedes instalar este script de múltiples formas según tu preferencia:

### 📦 Método 1: Clonación con Git (Recomendado)

Si prefieres descargar el repositorio completo y mantenerlo actualizado:

```bash
# 1. Clonar el repositorio
git clone https://github.com/bywarmx/agregar-virtualhost.git
cd agregar-virtualhost

# 2. Ejecutar el script instalador
sudo bash install.sh
```

### ⚡ Método 2: Instalación de una línea (Vía Curl)

Si no quieres clonar el repositorio y solo deseas instalar la herramienta directamente en tu terminal:

```bash
sudo curl -sSL https://raw.githubusercontent.com/bywarmx/agregar-virtualhost/main/install.sh | sudo bash
```

### 📂 Método 3: Descarga directa del Script

También puedes simplemente descargar el script principal y hacerlo ejecutable de manera manual:

```bash
sudo curl -sSL https://raw.githubusercontent.com/bywarmx/agregar-virtualhost/main/agregar_virtualhost.sh -o /usr/local/bin/agregar_virtualhost
sudo chmod +x /usr/local/bin/agregar_virtualhost
```

---

## 🚀 Guía de Uso

Una vez instalado, puedes ejecutar el comando `agregar_virtualhost` con privilegios `sudo`.

### Modo Interactivo

Si ejecutas el script sin argumentos, te guiará de manera interactiva:

```bash
sudo agregar_virtualhost
```

### Modo Rápido (Argumentos)

Puedes pasar el hostname y el directorio relativo opcional como argumentos para saltarte el prompt interactivo:

```bash
# Sintaxis:
# sudo agregar_virtualhost <dominio> [directorio_relativo]

# Ejemplo 1: Creará un virtualhost para 'archivos.ejemplo.com' en '/var/www/html/archivos'
sudo agregar_virtualhost archivos.ejemplo.com

# Ejemplo 2: Creará un virtualhost para 'app.midominio.com' en '/var/www/html/sitios/app'
sudo agregar_virtualhost app.midominio.com sitios/app
```

---

## 🔍 ¿Qué hace este script?

1. **Valida** que se ejecute como `root`.
2. **Normaliza y valida** el hostname (ej. `app.midominio.com`).
3. **Crea el DocumentRoot** en `/var/www/html/<directorio>` y establece los permisos:
   - Permiso `2775` (permite que los miembros del grupo creen archivos y hereden privilegios del grupo).
   - Propietario `bywarrior:www-data` (usuario local y grupo de Apache).
4. **Crea la configuración del VirtualHost** en `/etc/apache2/sites-available/<dominio-normalizado>.conf` con la siguiente estructura:
   ```apache
   <VirtualHost *:80>
       ServerName app.midominio.com
       DocumentRoot /var/www/html/app
       
       RewriteEngine On
       RewriteRule ^/app/?$ / [PT,L]
       RewriteRule ^/app/(.*)$ /$1 [PT,L]

       <Directory /var/www/html/app>
           Options Indexes FollowSymLinks
           AllowOverride All
           Require all granted
       </Directory>
       
       ErrorLog ${APACHE_LOG_DIR}/app-midominio-com-error.log
       CustomLog ${APACHE_LOG_DIR}/app-midominio-com-access.log combined
   </VirtualHost>
   ```
5. **Habilita el sitio** (`a2ensite`).
6. **Activa módulos** de Apache (`rewrite`, `autoindex`).
7. **Verifica la sintaxis** y recarga Apache.

---

## ☁️ Integración con Cloudflare Tunnel

Una vez configurado el VirtualHost local, agrega un nuevo Hostname público en tu túnel de Cloudflare pointing a:
- **Public Hostname:** `tu-dominio.com`
- **Service Type:** `HTTP`
- **URL:** `localhost:80` (o `127.0.0.1:80`)

Apache se encargará de enrutar las peticiones al `DocumentRoot` correspondiente basándose en el encabezado `Host` enviado por Cloudflare.
