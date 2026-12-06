# Guía Técnica de Desarrollo e Integración de Plugins de VideoCloub (`.vcp`)

> **Audiencia:** Desarrolladores de extensiones backend/frontend para VideoCloub (`v1.4.x`).
> **Formato estándar:** Paquete **`.vcp`** (*VideoCloub Plugin Package* — archivo ZIP con manifiesto `plugin.json` e integridad `SHA256SUMS`).
> **Instalación:** 100 % desatendida desde **Ajustes → Plugins** (arrastrar y soltar `.vcp` o `.zip`, sin consola ni reinicio del servidor) o vía API HTTP.

---

## 1. Arquitectura del Motor de Plugins

VideoCloub mantiene un núcleo estrictamente personal y doméstico (mediateca local/híbrida cifrada, reproducción directa/HLS/DLNA, catálogo editorial, control parental, verificación de audio e identificación de fichas con IA). Cualquier funcionalidad adicional —nuevas vistas, integraciones externas, automatizaciones, redes privadas o acciones sobre fichas— se desarrolla e integra como un **plugin externo aislado**.

### 1.1 Ciclo de vida en caliente (*Hot-Load* / *Hot-Unload*)

```mermaid
flowchart LR
    A["Administrador sube mi-plugin.vcp<br/>en Ajustes → Plugins"] --> B["POST /api/v1/plugins/upload<br/>(ADMIN_TOKEN · máx. 50 MiB)"]
    B --> C["Validación de seguridad:<br/>1. Anti Zip-Slip (within)<br/>2. Verificación SHA256SUMS<br/>3. Esquema plugin.json"]
    C --> D["Instalación atómica en<br/>${data_dir}/plugins/&lt;plugin_id&gt;/"]
    D --> E["Carga Python (importlib)<br/>register_services(app)<br/>register_routes(router, app)"]
    E --> F["Evento UI:<br/>videocloub:plugins-changed<br/>GET /api/v1/plugins/ui"]
    F --> G["Inyección en vivo:<br/>Menú + Barra superior + Slots<br/>+ Pestaña en Ajustes → Plugins"]
```

Al pulsar **Desactivar** o **Desinstalar**:
1. El servidor invoca `plugin.shutdown()` para detener hilos, clientes o sockets abiertos.
2. El `Router` elimina automáticamente todas las rutas etiquetadas con `plugin:<plugin_id>`.
3. La interfaz web dispara `videocloub:plugins-changed`, ejecuta las funciones de limpieza (`cleanup`) devueltas por widgets/slots y desmonta en vivo menús, botones y paneles de ajustes sin recargar la página.

---

## 2. Formato del Paquete `.vcp` y Estructura de Directorios

Un archivo **`.vcp`** es un contenedor **ZIP estándar** (compresión `DEFLATE`, tamaño máximo **50 MiB**; también se acepta la extensión `.zip`). El instalador admite los ficheros tanto en la raíz del ZIP como dentro de una única carpeta contenedora.

### 2.1 Estructura obligatoria y recomendada

```text
mi-plugin.vcp (ZIP)
├── plugin.json                # [OBLIGATORIO] Manifiesto declarativo y contrato UI
├── SHA256SUMS                 # [RECOMENDADO] Huellas SHA-256 de cada archivo del paquete
├── plugin.py                  # [OBLIGATORIO si hay backend] Entrypoint Python
├── README.md                  # [OPCIONAL] Documentación del plugin para usuarios
├── vc_mi_plugin/              # [RECOMENDADO] Paquete Python con namespace propio único
│   ├── __init__.py
│   ├── domain/
│   ├── adapters/
│   └── routes.py
└── assets/                    # [OBLIGATORIO si declara `ui`] Recursos web estáticos
    ├── plugin-ui.js           # Entrypoint ESM (JavaScript estándar ES2022)
    ├── views/                 # Vistas adicionales (opcional)
    ├── components/            # Componentes reutilizables (opcional)
    └── styles.css             # Hoja de estilos opcional (usando siempre tokens CSS)
```

> [!IMPORTANT]
> **Aislamiento de nombres Python (`sys.modules`):** Agrupa siempre tu código interno bajo un paquete con nombre único (por ejemplo `vc_mi_plugin/`). **Nunca** uses nombres genéricos en la raíz del plugin como `domain/`, `ports/`, `adapters/` o `utils/`, ya que podrían colisionar en `sys.path` / `sys.modules` con otros plugins instalados simultáneamente.

### 2.2 Extensiones permitidas en `assets/`

Por seguridad, el endpoint `GET /api/v1/plugins/<plugin_id>/assets/<path>` confina las lecturas estrictamente a `${data_dir}/plugins/<plugin_id>/assets/` (protección contra *path traversal*) y **únicamente** sirve las siguientes extensiones:

`.js` · `.mjs` · `.css` · `.json` · `.svg` · `.png` · `.webp`

---

## 3. Especificación del Manifiesto `plugin.json`

### 3.1 Reglas de validación

- **`plugin_id`** *(obligatorio)*: identificador único en minúsculas que cumpla `^[a-z0-9][a-z0-9_-]{1,63}$` (ej. `mi-extension`, `metadata-extra`).
- **`name`** *(obligatorio)*: nombre legible mostrado en la interfaz.
- **`version`** *(obligatorio)*: versión semántica `MAJOR.MINOR.PATCH` (ej. `1.0.0`).
- **`description`** *(recomendado)*: resumen breve mostrado en la tarjeta de **Ajustes → Plugins**.
- **`author`** *(opcional)*: autor o equipo responsable.
- **`capabilities`** *(opcional)*: lista de slugs válidos (`^[a-z0-9][a-z0-9_-]{1,63}$`) que describen las capacidades aportadas.
- **`entrypoint`** *(obligatorio si hay backend)*: formato `<modulo_python>:<funcion_factoria>` relativo a la raíz del plugin (ej. `plugin:create_plugin`).
- **`ui`** *(opcional)*: contrato declarativo de integración en la interfaz web.

### 3.2 Ejemplo completo de `plugin.json`

```json
{
  "plugin_id": "mi-extension",
  "name": "Mi Extensión para VideoCloub",
  "version": "1.0.0",
  "description": "Añade un panel personalizado y acciones rápidas dentro de las fichas de obra.",
  "author": "tu-usuario-o-equipo",
  "capabilities": [
    "mi_capacidad"
  ],
  "entrypoint": "plugin:create_plugin",
  "ui": {
    "module": "plugin-ui.js",
    "nav_items": [
      {
        "id": "panel",
        "label": "Mi Panel",
        "icon": "star",
        "route": "#/plugin/mi-extension/panel",
        "order": 35,
        "allow_restricted": false
      }
    ],
    "topbar_widgets": [
      {
        "id": "estado-rapido",
        "label": "Estado rápido",
        "order": 10,
        "allow_restricted": false
      }
    ],
    "settings_sections": [
      {
        "id": "configuracion",
        "title": "Configuración de Mi Extensión",
        "description": "Ajustes propios del plugin dentro de Ajustes → Plugins."
      }
    ],
    "slots": [
      {
        "id": "acciones-ficha",
        "target": "work-card.primary-actions",
        "order": 20,
        "allow_restricted": true
      }
    ]
  }
}
```

### 3.3 Iconos integrados para `nav_items[].icon`

| Valor `icon` | Icono SVG renderizado en el menú |
|---|---|
| `"search"` | Lupa |
| `"activity"` | Pulso / actividad |
| `"network"` | Red de nodos |
| `"star"` (o cualquier otro valor) | Estrella / extensión genérica |

---

## 4. Contrato Backend Python (`VideoCloubPluginPort`)

Tu `plugin.py` debe exponer la función factoría declarada en `entrypoint`, devolviendo una instancia que implemente los tres métodos obligatorios de `VideoCloubPluginPort` y, de forma recomendada, el método opcional `health_check()` de `PluginHealthPort`:

```python
"""Entrypoint del plugin `mi-extension`."""
from __future__ import annotations

import os
from typing import Any

from videocloub.entrypoints.http.router import Permission, Request, Response


class MiExtensionPlugin:
    plugin_id = "mi-extension"

    def __init__(self) -> None:
        self._app: Any = None
        self._state_dir: str | None = None

    def register_services(self, app: Any) -> None:
        """Se ejecuta al activar el plugin. Inicializa servicios y estado propio."""
        self._app = app
        cfg = app.config_manager.current()
        self._state_dir = os.path.join(cfg.layout.data_dir, "plugins", self.plugin_id, "state")
        os.makedirs(self._state_dir, exist_ok=True)
        app.services.register("mi_extension", {"activo": True, "state_dir": self._state_dir})

    def register_routes(self, router: Any, app: Any) -> None:
        """Registra rutas HTTP. IMPRESCINDIBLE etiquetarlas con `tag_since` para hot-unload."""
        before = len(router.routes())

        def get_info(_request: Request) -> dict[str, Any]:
            return {"plugin": self.plugin_id, "estado": "ok"}

        def post_accion(request: Request) -> Response:
            body = request.json_body(required=True)
            return Response.json({"recibido": body}, status=200)

        router.get(
            "/api/v1/mi-extension/info",
            get_info,
            permission=Permission.LAN_READ,
            summary="Estado de Mi Extensión",
        )
        router.post(
            "/api/v1/mi-extension/accion",
            post_accion,
            permission=Permission.ADMIN_TOKEN,
            summary="Ejecutar acción administrativa",
        )

        # OBLIGATORIO: etiqueta todas las rutas añadidas para limpieza automática al desactivar
        router.tag_since(before, f"plugin:{self.plugin_id}")

    def shutdown(self) -> None:
        """Libera hilos, sockets, subprocesos o ficheros abiertos al desactivar o cerrar."""
        self._app = None

    def health_check(self) -> dict[str, Any]:
        """Opcional (`PluginHealthPort`): expone salud aislada en `/api/v1/plugins/<id>/health`."""
        return {
            "status": "ok",
            "components": {
                "worker": {"status": "ok", "message": "Servicio del plugin operativo"},
            },
        }


def create_plugin() -> MiExtensionPlugin:
    return MiExtensionPlugin()
```

### 4.1 Reglas clave de integración Backend

1. **Etiquetado obligatorio de rutas (`router.tag_since`):** captura `before = len(router.routes())` antes de registrar tus endpoints y llama siempre a `router.tag_since(before, f"plugin:{self.plugin_id}")` al final. Sin esta línea, tus rutas quedarían huérfanas al desactivar el plugin.
2. **Prefijo de rutas propio:** expón tus rutas bajo `/api/v1/<plugin_id>/...` para evitar colisiones con el núcleo o con otros plugins.
3. **Niveles de permiso (`Permission`):**
   - `Permission.PUBLIC`: solo para recursos públicos sin datos sensibles.
   - `Permission.LAN_READ`: lectura segura desde redes de confianza (`trusted_networks`); nunca devuelvas credenciales ni tokens.
   - `Permission.PARENTAL_GATE`: protegido por control parental.
   - `Permission.ADMIN_TOKEN`: **obligatorio** para toda mutación de estado, configuración o escritura (`POST`, `PATCH`, `PUT`, `DELETE`), autenticado con `X-VideoCloub-Token` o `Authorization: Bearer <token>`.
4. **Salud aislada (`PluginHealthPort`):**
   - `/api/v1/system/readiness` pertenece **exclusivamente** al núcleo de VideoCloub.
   - Los plugins nunca deben alterar ni contaminar las sondas globales del núcleo; cualquier intento de registro en `app.component_registry` queda en cuarentena dentro de `PluginHealthRegistry`.
   - Expón tu salud mediante `health_check()`; VideoCloub la publicará automáticamente en `GET /api/v1/plugins/<plugin_id>/health` y la mostrará en la tarjeta del plugin en **Ajustes → Plugins** y en sus páginas `#/plugin/<id>/<page>`.
5. **Persistencia aislada:** guarda tu configuración, caché o base de datos propia dentro de `${data_dir}/plugins/<plugin_id>/` (derivado de `app.config_manager.current().layout.data_dir`). No modifiques el esquema SQLite del núcleo ni escribas fuera de tu directorio.
6. **Cierre limpio (`shutdown`):** si tu plugin lanza hilos (`threading.Thread`), temporizadores o subprocesos, deténlos con `timeout` acotado dentro de `shutdown()` para permitir recargas en caliente sin fugas de memoria.

---

## 5. Contrato Frontend Web (`assets/plugin-ui.js`)

VideoCloub es una SPA moderna **sin bundler y sin dependencias externas**, basada en **ES Modules nativos (`ES2022`)**. Tu archivo `assets/plugin-ui.js` se carga dinámicamente desde `/api/v1/plugins/<plugin_id>/assets/plugin-ui.js`.

### 5.1 Funciones exportables

```javascript
import { h, clear } from '/assets/js/core/dom.js';
import { toast } from '/assets/js/core/toast.js';

/**
 * 1. Renderiza cualquier página declarada en `ui.nav_items` (`#/plugin/<id>/<pageId>`).
 */
export async function renderPage(pageId, container, ctx) {
  // ctx = { params, query, path, api, descriptor, getHealth }
  clear(container);
  const info = await ctx.api.get('/api/v1/mi-extension/info');
  const health = await ctx.getHealth?.().catch(() => null);

  container.appendChild(
    h('section', { className: 'view', 'data-view': `plugin-${ctx.descriptor.plugin_id}` },
      h('div', { className: 'view-head' },
        h('h1', { className: 'view-title' }, 'Mi Panel'),
        h('p', { className: 'view-subtitle' },
          `Estado del servicio: ${info.estado} · Salud: ${health?.status || 'desconocida'}`),
      ),
      h('div', { className: 'card' },
        h('button', {
          type: 'button',
          className: 'btn btn-primary',
          onclick: () => toast({ tone: 'success', title: 'Listo', message: 'Acción completada.' }),
        }, 'Probar notificación'),
      ),
    ),
  );
}

/**
 * 2. Monta un widget en la barra superior (`ui.topbar_widgets`).
 *    Devuelve una función de limpieza `() => void` para hot-unload.
 */
export function mountTopbarWidget(widgetId, slot, ctx) {
  const btn = h('button', {
    type: 'button',
    className: 'icon-btn',
    'aria-label': 'Abrir Mi Extensión',
    onclick: () => { window.location.hash = '#/plugin/mi-extension/panel'; },
  }, '★');
  slot.appendChild(btn);
  return () => btn.remove();
}

/**
 * 3. Renderiza los paneles de configuración dentro de `Ajustes → Plugins` (`ui.settings_sections`).
 *    Cada plugin recibe su propia pestaña accesible (`role="tablist"` / `role="tabpanel"`).
 */
export async function renderSettings(sectionId, container, ctx) {
  // ctx = { api, descriptor, getHealth }
  clear(container);
  container.appendChild(
    h('div', { className: 'card' },
      h('h4', {}, 'Configuración de Mi Extensión'),
      h('p', { className: 'muted' }, 'Estos ajustes solo están activos mientras el plugin está habilitado.'),
    ),
  );
}

/**
 * 4. Monta controles contextuales en slots de vistas del núcleo (`ui.slots`).
 *    Devuelve una función de limpieza `() => void` invocada al cerrar la ficha o cambiar de temporada.
 */
export function mountSlot(slotId, container, ctx) {
  if (slotId !== 'acciones-ficha') return;
  const btn = h('button', {
    type: 'button',
    className: 'btn btn-sm',
    onclick: async () => {
      const localCard = await ctx.ensureLocalCard();
      await ctx.api.post('/api/v1/mi-extension/accion', { media_item_id: localCard.media_item_id });
      toast({ tone: 'success', title: 'Listo', message: `Acción lanzada para ${localCard.title}.` });
      ctx.reload();
    },
  }, ctx.existing ? 'Volver a procesar' : 'Procesar con Mi Extensión');
  container.appendChild(btn);
  return () => btn.remove();
}
```

### 5.2 Slots contextuales disponibles (`ui.slots[].target`)

Los plugins pueden inyectar controles dentro de las vistas del núcleo declarando entradas en `ui.slots` (`id`, `target`, `order`, `allow_restricted`):

| `target` | Ubicación en la interfaz | Contexto adicional recibido en `ctx` |
|---|---|---|
| `work-card.primary-actions` | Barra de acciones principales de la ficha (películas y series) | `card`, `isSeries`, `existing`, `partial`, `available`, `downloading`, `isChild`, `ensureLocalCard()`, `reload()`, `close()` |
| `work-card.status` | Zona de estado/avisos bajo la cabecera de la ficha | Igual que `work-card.primary-actions` |
| `work-card.episode-actions` | Acciones por episodio en cada fila de una serie | Todo lo anterior + `season`, `episode`, `episodeData`, `existing` (del episodio) |
| `work-card.season-actions` | Pie de la temporada seleccionada en una serie | Todo lo anterior + `season`, `seasonData` |
| `work-card.admin-actions` | Desplegable *Acciones administrativas* de la ficha | Igual que `work-card.primary-actions` (solo perfiles no infantiles) |
| `library.empty-actions` | Barra de acciones del estado vacío de la Biblioteca | `tab`, `search`, `isChild` |

> [!TIP]
> - **Perfiles infantiles / restringidos:** Por defecto, los `nav_items`, `topbar_widgets` y `slots` quedan ocultos en perfiles restringidos. Si un control debe estar disponible para perfiles infantiles, declara `"allow_restricted": true` y adapta su comportamiento comprobando `ctx.isChild`.
> - **Navegación desde una ficha modal:** Si tu botón navega hacia una vista de tu plugin (`window.location.hash = '#/plugin/mi-extension/panel'`), llama a `ctx.close()` para cerrar el modal de la ficha limpiamente.

### 5.3 Módulos compartidos del núcleo disponibles para importar

| Ruta de importación ESM | Utilidades disponibles |
|---|---|
| `/assets/js/core/dom.js` | `h(tag, props, ...children)`, `clear(el)`, `mount(parent, node)` |
| `/assets/js/core/toast.js` | `toast({ tone: 'info'\|'success'\|'warning'\|'danger', title, message })` |
| `/assets/js/core/focus.js` | `openDialog({ title, body, size })`, `createDrawer(...)`, `focusMain()` |
| `/assets/js/core/format.js` | `formatBytes(n)`, `formatRate(n)`, `relTime(iso)` |
| `/assets/js/core/state.js` | `state` (incluye `state.api` con `get`, `post`, `patch`, `del` autenticados) |
| `/assets/js/components/cards.js` | `emptyState(...)`, `errorState(...)`, `progressBar(...)`, `skeletonGrid(...)` |
| `/assets/js/components/modal.js` | `confirmDialog({ title, message, danger, confirmLabel })` |

> [!CAUTION]
> **Seguridad XSS:** Utiliza siempre `h(...)` y `textContent` para renderizar datos de usuario o de red. **Nunca** inyectes cadenas no confiables mediante `innerHTML`, ni cargues scripts o fuentes desde CDNs externos.

---

## 6. Sistema de Diseño Oficial («Lima Nocturna») y Accesibilidad

Para que tu plugin se integre visualmente como parte nativa de VideoCloub, utiliza siempre los **tokens CSS** del núcleo en lugar de colores fijos:

### 6.1 Paleta de colores principal

| Rol visual | Token CSS | Hex | Contraste WCAG AA |
|---|---|---|---|
| **Lienzo principal (fondo)** | `--bg-canvas` | `#10151D` | Base |
| **Superficie nivel 1 (tarjetas/paneles)** | `--bg-surface-1` | `#18212C` | Base paneles |
| **Superficie nivel 2 (elevada/cabeceras)** | `--bg-surface-2` | `#232B35` | Base elevada |
| **Borde sutil** | `--border-subtle` | `#2A3645` | Divisores |
| **Borde fuerte (inputs / botones)** | `--border-strong` | `#3A485B` | ≥ 3:1 UI |
| **Texto primario** | `--text-primary` | `#F0F3F7` | **14.6:1** sobre surface-1 |
| **Texto secundario** | `--text-secondary` | `#C5CFDD` | **10.3:1** sobre surface-1 |
| **Texto atenuado (ayudas/metadatos)** | `--text-muted` | `#A4B1C2` | **7.5:1** sobre surface-1 |
| **Acento primario (Lima Nocturna)** | `--accent-primary` | `#C5E99B` | **13.5:1** sobre canvas |
| **Texto sobre acento primario** | `--accent-primary-text` | `#1B2510` | **11.8:1** sobre acento |
| **Acento hover** | `--accent-strong` | `#D5FCA7` | Hover primario |
| **Estado Éxito** | `--status-success` | `#D7EBBB` | **12.8:1** sobre surface-1 |
| **Estado Aviso** | `--status-warning` | `#ECD9AE` | **11.7:1** sobre surface-1 |
| **Estado Peligro / Error** | `--status-danger` | `#FFB5A9` | **9.6:1** sobre surface-1 |
| **Estado Híbrido / Red** | `--status-hybrid` | `#93CDD0` | **9.2:1** sobre surface-1 |

### 6.2 Clases CSS del Shell y requisitos `WCAG 2.1 AA`

- **Estructura de vista:** `<section class="view">` con cabecera `<div class="view-head"><h1 class="view-title">…</h1><p class="view-subtitle">…</p></div>`.
- **Contenedores:** `.card`, `.stack`, `.card-row`.
- **Controles:** `.btn`, `.btn.btn-primary`, `.btn.btn-danger`, `.btn.btn-sm`, `.icon-btn`, `.input`, `.input.input-mono`, `.select`, `.muted`.
- **Responsive (`360px` – `4K`):** adapta siempre las filas con `flex-wrap: wrap` o grids fluidos. En móvil (`<= 767px`), tus `nav_items` se inyectan automáticamente también en la barra inferior.
- **Accesibilidad:** área táctil mínima de `44 × 44 px` (`--touch-min: 44px`), `aria-label` descriptivo en botones de solo icono, navegación completa por teclado (`:focus-visible`) y respeto a `prefers-reduced-motion: reduce`.

---

## 7. API HTTP de Gestión de Plugins (Desarrollo y Pruebas)

| Método | Ruta | Permiso | Descripción |
|---|---|---|---|
| `GET` | `/api/v1/plugins` | `ADMIN_TOKEN` | Lista todos los plugins instalados, estado y salud |
| `GET` | `/api/v1/plugins/ui` | `PUBLIC` | Devuelve los descriptores UI de los plugins activos |
| `GET` | `/api/v1/plugins/<plugin_id>/health` | `LAN_READ` | Estado de salud aislado del plugin |
| `GET` | `/api/v1/plugins/<plugin_id>/assets/<path>` | `PUBLIC` | Sirve un asset estático confinado del plugin activo |
| `POST` | `/api/v1/plugins/upload` | `ADMIN_TOKEN` | Instalación desatendida enviando el binario `.vcp` / `.zip` en el cuerpo |
| `POST` | `/api/v1/plugins` | `ADMIN_TOKEN` | Instala desde `{"zip_path": "..."}` o `{"source_dir": "..."}` en desarrollo local |
| `POST` | `/api/v1/plugins/<plugin_id>/enable` | `ADMIN_TOKEN` | Activa un plugin instalado en caliente |
| `POST` | `/api/v1/plugins/<plugin_id>/disable` | `ADMIN_TOKEN` | Desactiva un plugin en caliente invocando `shutdown()` |
| `DELETE` | `/api/v1/plugins/<plugin_id>` | `ADMIN_TOKEN` | Desinstala y elimina los archivos del plugin |

### Ejemplos rápidos de prueba con `curl`

```bash
export VC_URL="http://127.0.0.1:8765"
export VC_TOKEN="<tu_admin_token>"

# 1. Subir e instalar un paquete .vcp en caliente
curl -fsS -X POST "${VC_URL}/api/v1/plugins/upload" \
  -H "X-VideoCloub-Token: ${VC_TOKEN}" \
  --data-binary @dist/mi-extension.vcp

# 2. Comprobar su salud aislada
curl -fsS "${VC_URL}/api/v1/plugins/mi-extension/health"

# 3. Desactivar y volver a activar para verificar hot-unload / hot-load
curl -fsS -X POST "${VC_URL}/api/v1/plugins/mi-extension/disable" -H "X-VideoCloub-Token: ${VC_TOKEN}"
curl -fsS -X POST "${VC_URL}/api/v1/plugins/mi-extension/enable"  -H "X-VideoCloub-Token: ${VC_TOKEN}"
```

---

## 8. Empaquetado en `.vcp` con Integridad `SHA256SUMS`

Guarda el siguiente script (`build-vcp.sh`) para empaquetar tu plugin de forma reproducible e incluir automáticamente `SHA256SUMS`:

```bash
#!/usr/bin/env bash
set -euo pipefail

PLUGIN_DIR="${1:-.}"
OUT_DIR="${2:-./dist}"
mkdir -p "${OUT_DIR}"

python3 - "${PLUGIN_DIR}" "${OUT_DIR}" <<'PY'
import hashlib, json, sys, zipfile
from pathlib import Path

plugin_dir = Path(sys.argv[1]).resolve()
out_dir = Path(sys.argv[2]).resolve()
manifest = json.loads((plugin_dir / "plugin.json").read_text(encoding="utf-8"))
out_vcp = out_dir / f"{manifest['plugin_id']}.vcp"

files = [
    (p, p.relative_to(plugin_dir).as_posix())
    for p in sorted(plugin_dir.rglob("*"))
    if p.is_file()
    and "__pycache__" not in p.parts
    and p.suffix != ".pyc"
    and ".git" not in p.parts
    and p.name != "SHA256SUMS"
]

checksums = []
with zipfile.ZipFile(out_vcp, "w", compression=zipfile.ZIP_DEFLATED) as zf:
    for path, rel in files:
        data = path.read_bytes()
        checksums.append(f"{hashlib.sha256(data).hexdigest()}  {rel}")
        zf.writestr(rel, data)
    zf.writestr("SHA256SUMS", "\n".join(checksums) + "\n")

print(f"Paquete generado: {out_vcp} ({out_vcp.stat().st_size} bytes)")
PY
```

---

## 9. Checklist de Integración antes de Publicar

Antes de distribuir tu paquete `.vcp` a usuarios finales, verifica todos estos puntos:

1. **`plugin.json` válido** en la raíz con `plugin_id`, `name`, `version`, `description`, `entrypoint` y `ui`.
2. **Namespace Python único** (ej. `vc_mi_plugin/`) sin módulos genéricos sueltos que puedan colisionar con otros plugins.
3. **Rutas etiquetadas** con `router.tag_since(before, f"plugin:{self.plugin_id}")` y permisos `Permission.*` correctos (`ADMIN_TOKEN` en toda mutación).
4. **Salud aislada** implementada vía `health_check()` (sin tocar `/api/v1/system/readiness`).
5. **Cierre limpio (`shutdown`)** que detiene hilos, sockets y subprocesos sin bloqueos.
6. **Frontend seguro y nativo:** solo tokens CSS (`var(--...)`), sin CDNs externos, sin `innerHTML` inseguro, con funciones de limpieza (`() => void`) en widgets y slots.
7. **Perfiles infantiles respetados:** `allow_restricted` configurado conscientemente y comprobación de `ctx.isChild` cuando aplique.
8. **`SHA256SUMS` incluido** en el paquete `.vcp` y tamaño total `< 50 MiB`.
9. **Prueba end-to-end completa:** subir `.vcp` desde **Ajustes → Plugins** → comprobar vistas/slots/ajustes → desactivar (comprobar que desaparecen rutas HTTP y elementos del DOM) → reactivar → desinstalar limpiamente.
