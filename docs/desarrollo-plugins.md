# SDK v1 de VideoCloub para extensiones de terceros

El [ejemplo completo](../sdk/example) implementa un contador por perfil. Copia esa carpeta, cambia el identificador, crea el paquete firmado y súbelo en **Ajustes → Plugins**. Comprueba la huella, aprueba la clave para ese identificador, revisa los permisos y pulsa **Autorizar y activar**. El [archivo de tipos](../sdk/videocloub_sdk.pyi) permite configurar el autocompletado del editor. El intérprete proporciona el módulo en ejecución.

## 1. Contrato del paquete

Un `.vcp` es un ZIP con inventario obligatorio `SHA256SUMS`. Admite los archivos en la raíz o dentro de una única carpeta. Incluye `plugin.json`, los módulos Python en UTF-8 y la interfaz en `assets/`. Quedan excluidos los enlaces, puntos de reanálisis, bytecode, archivos especiales y archivos fuera del inventario. Usa rutas portables, sin nombres de dispositivo de Windows, dos puntos, puntos o espacios finales ni entradas que sólo se distingan por mayúsculas. Los máximos son 50 MiB comprimidos, 150 MiB extraídos, 2000 entradas, 64 KiB de manifiesto, 8 MiB de Python para el proceso efímero y 2 MiB por recurso web.

Usa el [manifiesto del ejemplo](../sdk/example/plugin.json). El identificador cumple `[a-z0-9][a-z0-9_-]{1,63}`. La versión admite entre uno y cuatro componentes numéricos. `capabilities` anuncia funciones para descubrimiento. El núcleo sólo concede acceso mediante `permissions.required` y `permissions.optional`. Los permisos obligatorios desconocidos impiden la activación. Los opcionales se conceden individualmente.

| Permiso | Acceso concedido por el núcleo |
|---|---|
| `ui.register` | Obligatorio si existe `ui`. Páginas, widgets, ajustes y acciones dentro de marcos aislados. |
| `storage.private` | `context.storage` es un diccionario JSON de hasta 64 KiB por plugin y perfil. Los cambios se guardan al terminar correctamente. |
| `library.read` | `context.library` contiene hasta 20 películas y 20 series filtradas por la política parental. Sólo incluye `id`, `title`, `year` y `media_type`. Habilita la proyección de ficha en los slots. |
| `library.adopt` | Incorpora al catálogo la ficha abierta con confirmación del usuario. Requiere `library.read` y `ui.register`. |
| `credentials.use` | `context.sign(nombre, mensaje)` solicita una firma HMAC-SHA256 sobre UTF-8. La respuesta HTTP añade `signature` hexadecimal. El secreto permanece en el núcleo. Usa claves exclusivas de esa integración. |
| `service.invoke` | Una operación por invocación sobre el servicio incluido o sobre un canal externo autorizado. |
| `library.availability` | Consulta la disponibilidad de una obra y sus episodios por ID local. |
| `library.import.background` | Opcional. Requiere editor aprobado, servicio vinculado, `library.import` y `service.lifecycle`. Permite añadir vídeos anteriores y futuros de perfiles adultos sin una sesión abierta. |
| `library.import` | Publica vídeo de un servicio en la biblioteca compartida. También requiere `service.invoke`. |
| `service.lifecycle` | Avisa al servicio al retirar una autorización. |
| `playback.register` | Reproduce rangos disponibles mediante el núcleo. También requiere `service.invoke`. |
| `library.catalog` | Entrega fichas y fuentes propias al servicio durante 12 horas renovables. Requiere `service.invoke`. |
| `library.background` | Opcional. Renueva automáticamente el [canal de fuentes](sdk-fuentes.md#servicio-en-segundo-plano) mientras siga autorizado. Requiere `library.catalog`, `service.invoke` y `service.lifecycle`. |
| `library.source.read` | Permite al servicio copiar vídeo local y de nube por rangos. Requiere `library.catalog` y `service.invoke`. |
| `playback.external` | Admite títulos externos sin ficha local. Requiere `playback.register` y `service.invoke`. |
| `ai.rank.background` | Opcional. Compara títulos de perfiles adultos sin cada confirmación manual. Requiere editor de confianza, servicio vinculado, `service.invoke` y `service.lifecycle`. Puede generar costes. |
| `ai.rank` | Puntúa coincidencias de texto con el modelo de metadatos. Cada consulta exige confirmación y puede generar costes. Funciona sin `service.invoke`. |
| `ai.local` | [Identificación local de audio](#servicio-local-de-identificación-de-audio) con los modelos del servidor. Requiere servicio vinculado, editor de confianza y autorización. |
| `ai.execute` | Solicita identificación de idioma por la bóveda de IA. También requiere `service.invoke`. Puede generar costes. |
| `events.subscribe` | Consulta cambios de obras visibles para el perfil. |
| `tv.actions` | Expone acciones declarativas en las fichas de Web TV. |

Declara estas ampliaciones en `permissions.optional`. El administrador las concede individualmente. Consulta [operaciones del SDK](#51-operaciones-del-núcleo) para conocer los datos de entrada y salida.

## 2. Backend aislado

El núcleo llama a la fábrica sin argumentos que indica `entrypoint`. La instancia expone `handle(context, action, payload)` y puede implementar `health_check()` para la prueba de activación. Devuelve valores JSON. Consulta `context.permissions` para saber qué permisos están activos. Sin la concesión correspondiente, `storage` y `library` valen `None`. El núcleo vuelve a validar cada operación privilegiada.

Cada llamada crea un proceso nuevo que recibe el código verificado en memoria. Si el núcleo no puede aplicar el aislamiento, rechaza la ejecución. Los plugins que sólo declaran interfaz pueden funcionar sin intérprete. Para mantener la compatibilidad usa módulos del paquete y módulos precargados como `json`, `re`, `math` y `datetime`.

- **Linux** usa `/usr/bin/python3`, `ctypes` y `libseccomp.so.2`. En Debian y Ubuntu instala `python3` y `libseccomp2`. El proceso arranca con entorno vacío. El filtro seccomp impide abrir archivos, acceder a la red y crear procesos una vez cargado el intérprete.
- **Windows x64** usa un AppContainer de privilegios reducidos (LPAC) con identidad y perfil temporales por llamada. El binario incluye un CPython independiente. El núcleo concede lectura y ejecución sobre una copia del intérprete y sólo transmite las rutas de entorno necesarias para el arranque y los canales de entrada y salida. Comprueba el token antes de reanudar el proceso. La única capacidad de Windows es `registryRead`, necesaria para iniciar CPython en Server 2022. El plugin conserva el acceso que Windows permite al perfil temporal y a recursos del sistema disponibles para LPAC. Guarda la biblioteca, la base de datos y los secretos en directorios privados, sin conceder acceso a contenedores de aplicaciones. Un Job Object limita el proceso y lo termina al cerrar el trabajo. No se conceden capacidades de red.

Los límites de `limits` sólo pueden reducir los máximos efectivos de un proceso, 128 MiB de memoria (espacio de direcciones en Linux y memoria comprometida en Windows), 2 segundos de CPU y 3 segundos de reloj por llamada. El servidor admite hasta cuatro intérpretes simultáneos, una acción en curso por plugin y 60 acciones por minuto por plugin. La petición acepta 64 KiB y la salida completa del intérprete 256 KiB.

Los paquetes antiguos sin SDK se ejecutan sin permisos adicionales. La compatibilidad se limita a registros locales de salud y servicios simulados y a rutas GET administrativas `/api/v1/<plugin_id>/<acción>` sin acceso a la petición real. La interfaz también queda aislada. Migra cualquier dependencia de `app`, SQL, rutas propias, procesos persistentes o APIs internas al contrato v1.

## 3. Interfaz

Entrega un módulo ESM autocontenido. Cada superficie recibe un marco con origen opaco, sin el DOM del núcleo, cookies accesibles, cliente HTTP ni estilos heredados. La política de contenido restringe las conexiones. Incluye el CSS en el módulo. El límite es de 32 marcos simultáneos por plugin. El navegador gestiona los recursos de esos marcos por separado de las cuotas Python.

Al abrir el marco, VideoCloub copia a `:root` las variables visuales públicas del tema. Usa `--font-sans`, `--text-sm`, `--text-primary`, `--text-muted`, `--bg-surface-2`, `--border-strong` y `--radius-md` para los controles. Para la acción principal combina `background: var(--accent-primary, #C5E99B)` con `color: var(--accent-primary-text, #1B2510)`. Incluye valores de respaldo para los núcleos anteriores. El núcleo ya dibuja el título y el cierre de los paneles de la barra superior.

Desde VideoCloub 1.17.3 el marco también recibe `--bg-glow`, los colores de contraste `--status-*-ink`, `--text-3xl`, `--space-5` y las sombras `--shadow-1`, `--shadow-2` y `--shadow-3`. Los controles heredan la tipografía de la aplicación.

| Declaración de `ui` | Exportación del módulo |
|---|---|
| `nav_items` con `id`, `label` y `order` | `renderPage(id, host, ctx)` |
| `topbar_widgets` | `mountTopbarWidget(id, host, ctx)` |
| `settings_sections` | `renderSettings(id, host, ctx)` |
| `slots` con `id`, `target` y `order` | `mountSlot(id, host, ctx)` |

Usa `await ctx.invoke(action, payload = {})` para recibir el valor de `result`. El canal privado del marco queda vinculado al plugin y a la revisión autorizada. El núcleo proporciona `tab`, `target`, `season` y `episode` cuando corresponde. Con `library.read` puede añadir `ctx.card` con `id`, `title`, `year`, `media_type`, `availability_state` y `external_id`. Los destinos incluyen `work-card.primary-actions`, `work-card.status`, `work-card.episode-actions`, `work-card.season-actions`, `library.empty-actions` y `library.network-content`. Los perfiles infantiles quedan bloqueados aunque el manifiesto incluya `allow_restricted`.

Usa `ctx.permissions` en JavaScript para consultar las concesiones activas. Con `library.availability` o `library.read`, `ctx.card.media_item_id` identifica la obra cuando la ficha tiene ID local. En fichas externas ya enlazadas también puede estar en `ctx.card.local_media_item_id`. Nunca conviertas un ID del proveedor en un ID local.

### Acciones desde una ficha en VideoCloub 1.10.1

Con `library.read`, `ctx.card.title` y `canonical_title` tienen los espacios normalizados. `external_id` identifica la obra en el proveedor cuando se conoce. Para series, `episodes` contiene hasta 1000 entradas `{season, episode, available}` ordenadas por temporada y capítulo. Comprueba `episodes_complete` antes de ofrecer una selección completa. Vale `false` si faltan datos, hay inconsistencias o se ha recortado la lista. Usa `ctx.season` y `ctx.episode` para la fila seleccionada, que puede quedar fuera de esa lista.

Usa los espacios de la ficha para botones breves. Se adaptan hasta 520 px de ancho y 480 px de alto. En temporadas largas, los marcos de episodios se crean y retiran según las filas visibles. Para los resultados, declara una página en `ui.nav_items` y ábrela directamente desde un clic.

```js
export function mountSlot(id, host, ctx) {
  if (!ctx.openPage) return
  const search = document.createElement('button')
  search.textContent = 'Buscar'
  search.onclick = async () => {
    try {
      await ctx.openPage('search', { intent: 'search' })
    } catch {
      host.textContent = 'Vuelve a abrir la ficha para buscar.'
    }
  }
  host.append(search)
}
```

`ctx.openPage` requiere `ui.register` y `library.read`. Admite los valores `search`, `plan`, `season`, `episode` y `all` para `intent`. VideoCloub cierra la ficha y entrega a `renderPage` el contexto original con `ctx.pageData = {intent}`, `ctx.card` y los números de temporada y episodio cuando corresponda. La entrega se hace una sola vez en memoria. Al recargar o entrar desde el menú, la página debe funcionar sin ese contexto.

Si existe `ctx.ensureLocalCard`, llama a `const { media_item_id } = await ctx.ensureLocalCard()` al confirmar la acción desde la ficha o su página de destino. El núcleo selecciona la obra, pide confirmación si es externa, incorpora sus metadatos una sola vez y actualiza `ctx.card.media_item_id`. Esta operación requiere `library.adopt`. La importación de vídeo requiere su propio permiso `library.import`. Si el usuario cancela o se pierde la autorización, se rechaza la promesa y debes interrumpir la acción. Las referencias del núcleo están vinculadas al plugin, revisión, perfil y sesión. Caducan a los 15 minutos o antes si se retira la autorización o se agota el espacio para referencias.

Con `ai.execute`, `ctx.audioLanguageAvailable` indica si la bóveda tiene asignada la tarea `audio_idioma` y el canal de audio figura operativo al cargar la interfaz. Esta consulta no envía muestras ni revela cuentas o claves. La ejecución puede fallar después. El servicio auxiliar puede preparar el audio en segundo plano. La interfaz inicia el trabajo autorizado mediante `ctx.invoke` y consulta su resultado con `jobs.status`.

### Modelos recomendados para muchas consultas

Recomienda al usuario [Gemini Decision 2 y Decision 1 de respaldo](manual-usuario.md#gemini-decision-para-muchas-consultas) para comprobar muchas pistas o comparar títulos. Desde 1.15.1, la bóveda aplica a cada modelo nativo sus propios límites locales de 200 solicitudes por minuto, 50.000 tokens de entrada por minuto y 20.000 solicitudes al día. La cuota efectiva de Google puede ser inferior. El plugin conserva el límite de operaciones del SDK y un solo trabajo en curso. El resto de los modelos comparte el límite de 12 trabajos de IA por hora y plugin, incluido un respaldo ordinario cuando se utiliza.

La autorización del plugin no permite elegir proveedor o modelo. La bóveda comprueba el proveedor y el modelo asignado a cada tarea. Si se rechaza la tarea antes de entregar la muestra, conserva su posición y espera antes de reintentar. Evita repetir un envío de resultado desconocido. [Admisión y consumo por modelo](03-arquitectura/gemini-decision-1.md#cupos-y-respaldo).

### Servicio local de identificación de audio

Desde VideoCloub 1.18.0, un servicio vinculado a un plugin firmado de confianza puede solicitar el permiso **opcional** `ai.local` junto con `service.invoke` y `service.lifecycle`. La inferencia se ejecuta en el servidor. El permiso permite trabajar en segundo plano para perfiles adultos y es independiente de `ai.execute`, reservado a proveedores externos. La biblioteca y los plugins comparten el instalador, la caché verificada y el turno de inferencia. Desactivar un consumidor no desactiva a los demás.

El intercambio usa el canal privado de servicios del SDK v1 y la revisión autorizada. El núcleo inicia las dos operaciones. No se exponen rutas del servidor, sesiones ni claves a la interfaz.

1. El núcleo envía `sdk.local.poll` con `profile_id=0` y `payload.state` igual a `downloading`, `ready`, `failed` o `unsupported`. En estado `ready`, `payload.models` contiene las huellas SHA-256 de los modelos disponibles. Si no hay trabajo o el servicio todavía no está listo, responde con `{"result":{}}`. Mantén las revisiones en espera durante la instalación.
2. En estado `ready` puedes entregar un corte por turno. Devuelve en `result` las cuatro propiedades de la tabla. Conserva la solicitud hasta recibir la respuesta y descarta las respuestas de trabajos cancelados o revisiones antiguas.
3. El núcleo responde al perfil de origen mediante `sdk.local.report`, con `payload.id` y `payload.result`. Devuelve `{"result":{"ok":true}}`. El dictamen puede ser `null` por falta de evidencia o un objeto con `idioma`, `confianza` y `dialogo`. Puede incluir `whisper:true` y una puntuación `voxlect` si hay español. Un único valor de acento no determina la variante de una pista. El consumidor decide cómo combinar los cortes.

| Propiedad | Contrato |
|---|---|
| `id` | Identificador aleatorio de 32 caracteres hexadecimales en minúsculas |
| `profile` | Entero positivo del perfil adulto propietario |
| `regional` | Booleano. Activa Whisper Tiny y la evaluación del acento español |
| `mp3` | MP3 en Base64 estándar, de 1.024 a 192.000 bytes antes de codificar. Se analizan hasta 20 segundos. Se recomienda mono a 16 kHz y 64 kbit/s |

El núcleo no envía estos cortes a la nube. Cualquier consulta externa exige su propia autorización. No guardes el audio en registros ni reintentes una solicitud cancelada. El servicio puede reutilizar modelos de instalaciones anteriores. Elimina una copia privada obsoleta solo tras comprobar que su contenido coincide con una huella comunicada por el servidor.

### 3.1 Puntuar coincidencias de texto

Con el permiso `ai.rank`, muestra la acción de comparar títulos cuando `ctx.rankingAvailable === true`. El núcleo vuelve a comprobar la disponibilidad al ejecutar. Desde VideoCloub 1.17.3, `ctx.rankingShared === true` indica que la comparación utiliza la cola compartida. En ese caso puedes indicar al usuario que puede haber espera. Si el indicador falta, evita suponer qué cuenta está configurada. El núcleo muestra el destino y solicita confirmación antes del envío.

Al pulsar la acción, llama a `ctx.invoke` con los datos que verá el usuario en la confirmación del núcleo.

```js
const job = await ctx.invoke("ai.rank", {
  card: {title: "Órbita", media_type: "series", year: 2025, season: 1, episode: 2},
  candidates: [{title: "Órbita S01E02", language: "es"}, {title: "Órbita S02", quality: "HD"}]
});
```

En `handle`, reenvía `action` y `payload` sin cambios mediante `return context.request(action, payload)` para las acciones `ai.rank` y `jobs.status`. El núcleo rechaza cambios del proceso aislado en la consulta confirmada. Si el usuario cancela, el modelo falla o la autorización caduca, mantén la ordenación local.

Utiliza `movie` o `series`, año opcional de 1800 a 2200 y, en series, temporada de 0 a 9999 y episodio de 1 a 99999 con temporada. Omite campos ausentes. Envía de 1 a 20 candidatos con título obligatorio y etiquetas opcionales `language` y `quality`. Los títulos admiten 200 caracteres y las etiquetas 48. Excluye enlaces, rutas, identificadores y secretos. Envía únicamente los campos indicados.

Desde 1.15.3, `ctx.rankingTargeted` permite enviar `pack: true` en los candidatos de series y `card.target_language` con un código de audio admitido, `multi`, `original` o `vose`. Omite el idioma si no hay preferencia. Con idioma la respuesta exige también `language_scores`, un entero de 0 a 100 por candidato en el mismo orden. Mide indicios de audio en el título. `scores` sigue midiendo la identidad de la obra o la inclusión del capítulo en el paquete.

El permiso independiente `ai.rank.background` permite al núcleo consultar al servicio activo con `sdk.rank.poll`, perfil 0 y carga vacía. Responde con `{}` o una petición pendiente con `id` (32 dígitos hexadecimales en minúsculas), `profile` (perfil adulto) y `ranking` (mismo contrato de texto). El núcleo devuelve `sdk.rank.report` con ese `id` y `result`, que será nulo si no hay puntuación disponible. Las solicitudes se vinculan a la revisión activa. Evita repetir una petición ya entregada y limita la espera. Cada lote admite un solo envío al modelo, sujeto a los cupos. Conservar la ordenación local permite continuar sin conexión ni permiso.

La bóveda reutiliza resultados válidos de la misma asignación. Por defecto, cada confirmación permite una sola petición por lote y se puede elegir un respaldo disponible antes del envío. Si el cuadro de confirmación incluye la pareja nativa de Decision 2 y 1 de la misma cuenta, al aceptar autorizas también un intento de respaldo sobre los mismos datos si falla el principal. El marco del núcleo gestiona esta confirmación. El plugin no puede activarla desde el contenido del lote.

Para una asignación antigua, en **Ajustes → Inteligencia artificial → Distinguir títulos parecidos** pulsa **Comprobar modelo principal para puntuar títulos con IA**. Basta con validar un modelo. La comprobación envía una consulta sintética que puede generar costes. En `GET /api/v1/ai/status`, `data.ai_vault.accounts[].validated_metadata_roles` muestra los roles comprobados y `data.ai_vault.ranking_available` informa de la disponibilidad de la bóveda sin contactar al proveedor.

## 4. Administración y actualizaciones

Todas las rutas siguientes se expresan relativas a `/api/v1/plugins`. Para administración remota se requiere autenticación administrativa o un perfil adulto desbloqueado según la política del servidor. En modo doméstico sin perfiles ni token obligatorio también se admite administración local por loopback.

| Método y ruta | Operación |
|---|---|
| `POST /upload` | Cuerpo binario del ZIP o VCP. También se admite `POST` a la raíz con `zip_path` local. La instalación desde `source_dir` requiere firma oficial o global. |
| `GET` en la raíz | Revisa la versión, `revision`, permisos, `unsupported`, `grants` y estado. |
| `POST /<id>/trust` | Envía `{"revision":"…","fingerprint":"…","trusted":true}` para aprobar al editor de este plugin o `false` para revocar. La respuesta incluye `data.plugin` con una revisión nueva. |
| `POST /<id>/retry-revocations` | Reintenta avisar al servicio de las autorizaciones retiradas. La lista `pending_revocations` incluye identificadores con avisos pendientes, incluso tras desinstalar. |
| `POST /<id>/enable` | Envía `{"revision":"…","grants":["ui.register","storage.private"]}`. Incluye los obligatorios y los opcionales aprobados. |
| `POST /<id>/invoke` | Envía `{"revision":"…","action":"read","payload":{}}`. Acción de 1 a 80 letras ASCII, números, puntos, guiones o guiones bajos. |
| `POST /<id>/credentials/<nombre>` | Guarda o rota `{"secret":"…"}` para el perfil actual. Clave de 16 a 4096 caracteres. Usa `DELETE` para borrarla. |
| `GET /ui`, `GET /<id>/health` | Descriptores autorizados y resultado de la comprobación al cargar. |
| `POST /<id>/disable` | Revoca permisos, invalida la revisión y conserva datos. |
| `DELETE /<id>` | Retira el paquete y borra sus datos y credenciales de todos los perfiles. |

### Confianza y permisos

En la primera instalación el plugin SDK v1 queda desactivado. En **Ajustes → Plugins** compara la huella con la que publica el desarrollador por otro canal. **Confiar en este editor para este plugin** solo afecta a ese identificador. Elige los permisos y pulsa **Autorizar y activar**. **Retirar confianza** desactiva el plugin y elimina sus permisos. Ambas decisiones invalidan la revisión anterior.

| `trust` | Origen | Autorización |
|---|---|---|
| `official` | Firma oficial o clave global de compatibilidad | Permisos declarados y compatibles |
| `trusted` | Clave aceptada localmente para este identificador | Los mismos permisos disponibles que para la firma oficial |
| `unknown` | Firma válida de editor sin aprobar | Modo restringido hasta aprobar su huella |
| `unsigned` | Inventario íntegro sin prueba del origen | Modo restringido para el archivo exacto |

`blocked` enumera permisos que impide la política. `unsupported` indica requisitos que la plataforma no admite. Toda activación exige conceder los permisos obligatorios y cada opcional se elige por separado.

En modo restringido envía también `artifact_sha256` con el SHA-256 del archivo subido. Se permite `ui.register`. Si el plugin declara tanto `service.invoke` como `service.lifecycle`, puedes conceder ambos juntos para un canal que el administrador haya configurado por separado. El servicio puede usar la red y el disco. Usa un estado dedicado o revisa la actividad anterior que compartirá el perfil. En el panel, indica las acciones que documenta el servicio y confirma el acceso. La API requiere los campos siguientes en `POST /<id>/enable`.

```json
{
  "revision": "revisión actual",
  "artifact_sha256": "huella del VCP",
  "grants": ["ui.register", "service.invoke", "service.lifecycle"],
  "service_approval": {
    "binding": "valor de service_binding del plugin",
    "actions": ["status", "search", "results"],
    "allow_existing_activity": true
  }
}
```

El núcleo limita esta excepción al perfil adulto actual, la revisión nueva, el canal local y las acciones elegidas. `sdk.*` está reservado. En Linux el servicio debe usar el mismo usuario del sistema. Si cambia el canal, vuelve a autorizarlo. Al desactivar, el núcleo corta el acceso inmediatamente y envía la revocación al servicio. Si falta confirmación, comprueba los trabajos en el servicio. El núcleo reintenta avisar al arrancar y el panel permite reintentarlo manualmente.

Si el plugin rechaza una acción por falta de permisos, puede lanzar `PermissionError("Operación no autorizada")` desde `handle`. El núcleo devuelve HTTP 403 con un mensaje genérico. Los parámetros inválidos se indican con `ValueError` y devuelven HTTP 422. Los errores de sistema con código de error conservan el tratamiento de fallo de ejecución.

### Actualizaciones

En **Ajustes → Plugins → Actualizaciones**, guarda el repositorio público de GitHub como `propietario/proyecto` o URL HTTPS. El campo opcional `sdk.repository` de `plugin.json` permite sugerir ese origen. El administrador debe guardarlo antes de la primera consulta. Para desvincularlo, desmarca el modo automático, vacía el campo y guarda.

**Buscar actualizaciones** consulta la última publicación estable. En un plugin SDK pulsa **Actualizar** para revisar el paquete. El modo automático es opcional por plugin y requiere una firma oficial o un editor aprobado. El servidor comprueba los plugins pendientes al minuto de arrancar y vuelve a consultarlos cada 24 horas desde la última comprobación. Al retirar la confianza se desactiva el modo automático. En el SDK la comprobación automática deja la versión disponible hasta que el administrador confirme. Los permisos disponibles se muestran marcados y el administrador puede excluir los opcionales o cancelar. **Autorizar, actualizar y activar** aplica la selección y reinicia el servicio.

Con una versión anterior instalada, `POST /upload`, la instalación desde ruta y la acción `install` de `POST /<id>/updates` devuelven `data.preview` para un paquete SDK. La vista previa verifica el paquete sin ejecutar su código ni retirar la revisión anterior. Para confirmar, repite la petición con el objeto `approval` en el JSON o en la cabecera `X-VideoCloub-Update` en formato JSON si subes el binario. Incluye `revision`, `digest` y `fingerprint` de la vista previa y la lista `grants`. Envía `trust_editor: true` únicamente si el administrador ha aprobado de forma explícita una clave desconocida.

Para servicios incluidos envía `binding: "managed"` y `allow_managed_service: true`. Para un servicio externo envía en `binding` el valor de `service_binding` y añade `service_approval` si sigue en modo restringido. Si cambia la revisión, el paquete, la clave o el canal, hay que repetir la revisión. Tras instalar, comprueba el campo `enabled` de la respuesta de actualización o de `plugin`. Si falla el arranque, consulta la salud del plugin y reintenta la activación. Los clientes que necesiten instalar un paquete local desactivado pueden indicar `enabled=false` en la consulta de subida o `enabled: false` en el JSON de instalación desde ruta.

Publica una etiqueta como `v1.2.0` o `1.2.0` que coincida con la versión del manifiesto. Adjunta el paquete completo con el inventario y la firma como `<plugin_id>.vcp` o `<plugin_id>-1.2.0.vcp`. También se admite un único VCP o, en su ausencia, un único ZIP adjunto. Los commits de la rama y los archivos de código fuente generados por GitHub no se instalan. La instalación se cancela si falla la comprobación de integridad del plugin local.

También puedes subir manualmente una versión superior con el mismo identificador. Una vez instalado un paquete firmado, se exige la misma clave para actualizarlo. La aprobación local del editor se conserva entre versiones. Se rechazan la pérdida de firma, el cambio de clave y el retroceso al contrato antiguo. Un paquete sin firma puede migrar a una versión firmada. Al confirmar se invalida la revisión anterior y se registran únicamente los permisos aprobados para la nueva. Los paquetes restringidos requieren consentimiento nuevo y carecen de acceso al almacenamiento privado y a las credenciales. La comprobación de ejecución del código de un editor sin aprobar se aplaza hasta la activación.

Los datos están en `<data_dir>/plugin-private`. Las claves se cifran con AES-GCM y se vinculan al plugin, perfil y nombre. La clave maestra local comparte este directorio y debe protegerse también en copias de seguridad. Un administrador con acceso a toda la carpeta puede descifrar las credenciales.

## 5. Servicio auxiliar opcional

### Servicio incluido en el VCP

Para habilitar el arranque automático en VideoCloub 1.9.0 o posterior, incluye `service/service.py` y todas sus dependencias en el inventario firmado. Declara estos campos en el manifiesto y añade los permisos de la interfaz si procede.

```json
{
  "managed_service": {"runtime":"python3.12","entrypoint":"service.py"},
  "permissions": {"required":["service.invoke","service.lifecycle"]}
}
```

La primera instalación deja el plugin desactivado. En **Ajustes → Plugins** revisa la huella y aprueba al editor si lo reconoces. **Autorizar y activar** concede al servicio acceso a la red y a su directorio privado. Solo admite editores oficiales o aprobados para el ID concreto. El servicio puede ejecutar código nativo, comunicarse con otros equipos y conservar la actividad de los perfiles. Comprueba su procedencia y las políticas de red y almacenamiento del servidor.

La API devuelve `service_mode: "managed"` si el servicio va a iniciarse automáticamente. Envía `allow_managed_service: true` junto con la revisión y los permisos a `/enable`. El núcleo prepara el estado por plugin y huella, comprueba los archivos y ejecuta el servicio con `--stdio --directory <datos> --revision <revisión>`. El binario de VideoCloub incluye CPython 3.12. En desarrollo usa Python 3.12. En Linux se requiere una cuenta sin privilegios y libseccomp. El núcleo prefiere Landlock ABI 3 o posterior y, si falta, selecciona automáticamente Bubblewrap sin privilegios. En Windows x64 se usa un proceso LPAC con capacidades de Internet y un límite de un proceso. Si falla el aislamiento o el arranque, el plugin queda desactivado.

Con Bubblewrap, el servicio ve su código en `/service` y los datos persistentes en `/state`. Usa el directorio recibido en `--directory` y guarda rutas relativas. El proceso conserva la red autorizada y el canal de entrada y salida estándar. No puede ejecutar otros binarios directamente. Para extraer audio se admite `subprocess.run` con `ffmpeg` o `ffprobe` del sistema, argumentos en lista, entorno vacío, entrada binaria o por descriptor y salida binaria. Un proceso separado limitado a esos dos ejecutables aplica el aislamiento y limita los archivos de salida a 16 MiB.

En desarrollo, el lanzador busca `service-runtime/bin/bwrap` junto a `service_runner.py` o `/usr/bin/bwrap`. En equipos con AppArmor que restringe los espacios de usuario se prefiere la ruta del sistema si existe. El empaquetado Linux compila Bubblewrap 0.12.0 desde el archivo fuente verificado con SHA-256. Requiere GCC, Meson, Ninja, pkg-config y las cabeceras de libcap en el equipo de compilación. Las instalaciones con una unidad personalizada deben permitir al servidor crear espacios de nombres de usuario, montaje, PID, IPC y UTS para esta alternativa. Si el administrador lo impide, el núcleo conserva la restricción.

Lee una línea JSON UTF-8 de stdin por solicitud y escribe una sola línea en stdout con vaciado inmediato del búfer. El sobre siempre incluye `revision`. Reserva el perfil cero para el núcleo. Responde a `sdk.ready` tras inicializarte en un máximo de 15 segundos. En `sdk.shutdown` confirma y termina. Ambas acciones reciben `payload={}` y esperan `{"result":{"ok":true}}`. Termina también al cerrarse stdin. Tras una caída, la siguiente llamada reinicia el proceso sin repetir la orden fallida.

Al cerrar VideoCloub se conserva la autorización. Al desactivar, actualizar, retirar la confianza o desinstalar, el núcleo intenta `sdk.lifecycle` y detiene el proceso aunque falle la notificación. Comprueba la revisión antes de restaurar tareas. La carpeta de datos permanece tras la desinstalación. Cambiar de editor crea otra carpeta.

### Servicio externo

Un canal configurado por el administrador antes de la activación tiene prioridad y la API indica `service_mode: "external"`. Para usar el servicio incluido, desactiva el plugin, retira la configuración externa y reinicia el servidor antes de autorizarlo. No se migran datos entre servicios.

Para operaciones largas también puedes instalar por separado un servicio con permisos y cuotas propios. En **Linux**, en el entorno del servidor establece, por ejemplo, `VIDEOCLOUB_PLUGIN_SOCKET_MI_PLUGIN=/run/mi-plugin/api.sock` para `mi-plugin`. Usa un directorio protegido y comprueba la identidad del cliente en el servicio. El nombre de variable emplea el ID en mayúsculas con guiones convertidos a guiones bajos. Si el ID original contiene `_`, el sufijo es `_` seguido de los bytes del ID en hexadecimal minúsculo.

En **Windows x64**, asigna a la misma variable el nombre de una canalización local de mensajes. Para `mi-plugin` usa `\\.\pipe\videocloub-mi-plugin` y, si necesitas distinguir instalaciones, añade un punto y un sufijo de hasta 48 letras minúsculas ASCII, dígitos, guiones o guiones bajos. Ejemplo en la sesión de PowerShell que inicia VideoCloub.

```powershell
$env:VIDEOCLOUB_PLUGIN_SOCKET_MI_PLUGIN = '\\.\pipe\videocloub-mi-plugin.casa'
```

El servicio Windows debe usar la misma cuenta local que VideoCloub. Crea la canalización con el SID de esa cuenta como propietario y una ACL que sólo le conceda acceso a ella. Usa `PIPE_TYPE_MESSAGE`, `PIPE_READMODE_MESSAGE`, `PIPE_REJECT_REMOTE_CLIENTS` y `FILE_FLAG_FIRST_PIPE_INSTANCE`. El núcleo verifica el propietario antes del envío y abre la conexión con nivel de suplantación anónimo. Cada conexión lleva una transacción con una línea JSON por mensaje. El servicio debe mantener la conexión hasta que el cliente lea la respuesta y cierre su extremo. El paquete de Windows incluye `pywin32` para el núcleo. El servicio gestiona sus propias dependencias.

El proceso aislado del plugin no recibe el nombre del canal. El servicio auxiliar es un programa de confianza instalado por separado. Cualquier proceso de esa cuenta con acceso al canal podría enviar solicitudes, de modo que conviene usar una cuenta dedicada sin privilegios administrativos.

Con `service.invoke`, termina la acción Python con `return context.service(action, payload)`. El núcleo abre el canal local configurado y envía una línea JSON UTF-8 de hasta 64 KiB con el perfil determinado por el servidor.

```json
{"version":1,"plugin_id":"mi-plugin","profile_id":1,"action":"status","payload":{}}
```

El servicio debe verificar identidad, perfil, acción y parámetros. Responde en menos de 5 segundos con una línea `{"result":...}` o `{"error":"..."}` de hasta 256 KiB. Sólo las llamadas internas a `sdk.asset.read` de un servicio independiente disponen de hasta 30 segundos por bloque, incluida la conexión. El plazo no se reinicia al recibir una respuesta parcial. Para trabajos largos devuelve un identificador y consulta su estado en llamadas posteriores. La desactivación bloquea nuevas operaciones. El servicio independiente es responsable de cancelar las tareas ya aceptadas.

El [contrato de fuentes](sdk-fuentes.md) detalla el canal privado de servicio, sus límites específicos y la reproducción de títulos externos. Las consultas de fuentes sólo viajan por ese canal.

### 5.1 Operaciones del núcleo

En Python solicita una sola operación por invocación. El núcleo la ejecuta después de finalizar el proceso aislado y entrega la respuesta a `ctx.invoke` en JavaScript. No combines `context.request` con `context.service` o `context.sign`. El servidor comprueba el permiso, la revisión instalada y el perfil activo. Cuando los perfiles están habilitados, selecciona un perfil adulto desbloqueado.

```python
class Plugin:
    def handle(self, context, action, payload):
        if action == "estado" and "library.availability" in context.permissions:
            return context.request("library.availability", {"media_item_id": payload["media_item_id"]})
        if action == "trabajo":
            return context.request("jobs.status", {"job_id": payload["job_id"]})
        raise ValueError("Acción no disponible")
```

| Operación | Parámetros | Resultado |
|---|---|---|
| `library.availability` | `media_item_id` y, para continuar, `after_episode_id` | `media_item_id`, `media_type`, `title`, `year`, `available`, `episodes` y `next_after_episode_id`. Hasta 100 entradas con `episode_id`, `season`, `episode` y `available`. |
| `library.import` | `asset_id`, `media_item_id`, `episode_id` para series y `sha256` hexadecimal en minúsculas | Trabajo. Al completarse entrega `media_item_id`, `episode_id`, `video_file_id` y `sha256`. |
| `playback.register` | `asset_id`, `media_item_id` y `episode_id` para series | `url`, `expires_in` en segundos, `size` y `ranges`. Llama a `await ctx.play(result.url)` desde el mismo marco para abrir el reproductor. |
| `ai.rank` | `card` y `candidates` según [el contrato de texto](#31-puntuar-coincidencias-de-texto) | Trabajo. `result.scores` contiene un entero entre 0 y 100 por candidato, en el orden de entrada. |
| `ai.execute` | `task` igual a `audio_idioma` y `asset_id` | Trabajo. Devuelve `idioma`, `confianza` y `dialogo`. La comprobación binaria incluye también `objetivo`. |
| `jobs.status` | `job_id` | Requiere la concesión original. Devuelve `job_id`, `status` y, si ha terminado correctamente, `result`. |
| `events.subscribe` | `cursor` opcional | Devuelve `cursor` y `events` con `media_item_id` y `type` igual a `changed` o `removed`. |

Los trabajos empiezan con `{"job_id":"…","status":"pending"}`. Consulta el estado cada 2–5 segundos hasta recibir `done` o `failed`. El núcleo admite un trabajo activo por plugin y dos en total. Conserva los resultados cinco minutos. Los identificadores de trabajo y revisión tienen 32 caracteres hexadecimales. Los trabajos, enlaces y cursores son temporales y están vinculados al plugin, revisión, perfil y sesión. Se invalidan al revocar la concesión o reiniciar el servidor.

La primera suscripción establece el punto inicial. Guarda el último cursor y reemplázalo tras cada consulta. Cada página devuelve hasta 100 cambios netos de las obras visibles, incluidas las variaciones de disponibilidad de sus episodios. Sólo se informa de la desaparición de obras previamente visibles. Hay un cursor activo por sesión y plugin, hasta ocho en el servidor, con 30 minutos de vigencia y un máximo de 50 000 obras. Si el cursor caduca, vuelve a consultar la disponibilidad y abre una suscripción nueva.

### 5.2 Entrega de archivos y revocación

Si hay alguna ampliación concedida, el sobre del servicio incluye también `revision`. El espacio de acciones `sdk.*` está reservado al núcleo. El servicio debe comprobar el plugin, la revisión y el perfil antes de entregar cada bloque. Asigna a cada archivo un `asset_id` opaco que cumpla `[a-zA-Z0-9_-]{1,96}` y cuya identidad permanezca estable. Un cambio de fuente debe generar otro identificador.

| Acción enviada al servicio | `payload` | Ejemplo del contenido de `result` |
|---|---|---|
| `sdk.asset.describe` | `{"asset_id":"clip_1"}` | `{"size":2000,"format":"mp4","complete":false,"ranges":[[0,800],[1600,2000]]}` |
| `sdk.asset.read` | `{"asset_id":"clip_1","offset":0,"length":3}` | `{"data_b64":"YWJj"}` |
| `sdk.lifecycle` | `{"event":"disabled","revision":"…"}` | `{"ok":true}` |

Las posiciones son bytes. Los rangos incluyen el inicio y excluyen el final. Se admiten hasta 128 rangos ordenados sin solapamientos. Un archivo completo puede omitirlos. Responde con exactamente los bytes solicitados en Base64 estándar, hasta 128 KiB de datos binarios por bloque.

Para verificar un idioma concreto, incluye `target_language` en la respuesta a `sdk.asset.describe` del MP3. Guarda el código junto al fragmento al crearlo. Se admiten `es-ES`, `es-419`, `es-any`, `en`, `fr`, `it`, `pt`, `de`, `ja`, `ko`, `ca`, `eu`, `gl` y `hi`. Omite el campo para identificar el idioma libremente. El núcleo rechaza códigos desconocidos antes de leer el audio.

Cuando el resultado incluye `objetivo`, `confianza` es la probabilidad del sí. Con al menos 0,80 se confirma el idioma (`es` para `es-any`). Por debajo del umbral se devuelve `indeterminado`. En este modo `dialogo: false` solo indica que no se ha confirmado habla en el idioma solicitado. No permite inferir silencio ni otro idioma. Los núcleos anteriores omiten `objetivo` y mantienen la identificación habitual.

- La importación admite MP4, MKV, AVI y WebM completos de hasta 32 GiB. Comprueba el tamaño, SHA-256, el episodio y el flujo de vídeo con FFprobe. El núcleo elige la primera raíz local del tipo de obra, exige permiso de escritura y publica mediante enlace físico en el mismo volumen. Repetir la misma importación conserva el ID mientras se mantengan la raíz, el archivo y la asociación. El catálogo es compartido y mantiene su política de edad.
- Para [AVI externo completo](sdk-fuentes.md#reproducción-externa), el núcleo convierte el vídeo a MP4 progresivo con FFmpeg. La URL permite iniciar conexiones durante 15 minutos. Cada sesión abierta puede continuar hasta seis horas mientras se mantenga autorizada. Para permitir [saltos por tiempo](sdk-fuentes.md#búsqueda-temporal-en-avi) en AVI indexados, incluye `duration_seconds` en `sdk.asset.describe` y admite lecturas en cualquier orden.
- El enlace de reproducción caduca a los 15 minutos. El cliente HTTP necesita la autorización habitual. Cada solicitud vuelve a consultar los rangos y sólo entrega datos hasta el siguiente hueco. Un inicio no disponible devuelve HTTP 416. El navegador debe admitir el contenedor y los códecs. No hay transcodificación de archivos parciales.
- La tarea de IA admite un MP3 completo de hasta 512 KiB y 60 segundos. Se aplican los [cupos por modelo](#modelos-recomendados-para-muchas-consultas). La muestra puede llegar al proveedor principal y al de respaldo. Se devuelve un único dictamen por muestra.
- Con `service.lifecycle` el núcleo envía la revisión saliente y `profile_id=0` para todas sus sesiones. Los eventos son `revoked`, `updated`, `disabled` y `uninstalled`. El servicio debe detener los trabajos e invalidar la revisión de forma idempotente. El núcleo revoca localmente aunque el aviso falle. El envío se intenta una vez. Un servicio externo desconectado debe aplicar su propia caducidad.

### 5.3 Acciones en Smart TV

Con `tv.actions` y `ui.register` declara hasta cuatro botones en `ui.tv_actions`, por ejemplo `[{"id":"tv.activity","label":"Actividad"}]`. La vista de catálogo de `/tv/` los muestra al abrir una ficha vinculada a una obra local. Hace falta autorización para invocar plugins desde el navegador y, si se usan perfiles, el mismo adulto desbloqueado en la web y la TV. El núcleo llama a `handle` con el ID de la acción y `{"media_item_id":45}`. Devuelve `{"message":"En curso"}` para mostrar texto plano de hasta 160 caracteres. La TV conserva su interfaz nativa y la navegación con mando.

## 6. Empaquetado en `.vcp` con firma Ed25519

Para publicar con una clave propia incluye `SHA256SUMS.pub` en la raíz y en el inventario. Usa una clave pública Ed25519 en formato PEM SubjectPublicKeyInfo. Firma los bytes exactos de `SHA256SUMS`, incluido el salto de línea final, y guarda la firma binaria de 64 bytes en `SHA256SUMS.sig`. Estos dos archivos de control quedan fuera del inventario. Publica por separado la huella SHA-256 de la clave en DER SubjectPublicKeyInfo con 64 dígitos hexadecimales minúsculos. Conserva la misma clave para futuras versiones.

La firma oficial sin archivo público y las firmas en Base64 siguen siendo compatibles. La variable heredada `VIDEOCLOUB_PLUGIN_PUBLIC_KEY_PEM` otorga confianza global adicional. Para un editor independiente usa la aprobación limitada al identificador desde el panel.

Un paquete SDK v1 sin firma omite tanto `SHA256SUMS.pub` como `SHA256SUMS.sig`. El inventario permite comprobar los archivos pero cualquiera que los modifique también puede regenerarlo. Una firma inválida, una clave sin firma o un inventario incompleto provocan el rechazo del paquete.

El empaquetador necesita Python con `cryptography` y la variable `PLUGIN_SIGNING_KEY_FILE` apuntando a una clave privada Ed25519 PEM fuera del directorio del plugin. Mantén esa clave en el equipo de firma.

Guarda el siguiente script (`build-vcp.sh`) para empaquetar tu plugin de forma reproducible e incluir automáticamente `SHA256SUMS`:

```bash
#!/usr/bin/env bash
set -euo pipefail

PLUGIN_DIR="${1:-.}"
OUT_DIR="${2:-./dist}"
mkdir -p "${OUT_DIR}"

python3 - "${PLUGIN_DIR}" "${OUT_DIR}" <<'PY'
import hashlib, json, os, re, sys, zipfile
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from pathlib import Path

plugin_dir = Path(sys.argv[1]).resolve()
out_dir = Path(sys.argv[2]).resolve()
key_path = Path(os.environ["PLUGIN_SIGNING_KEY_FILE"]).resolve()
if key_path.is_relative_to(plugin_dir):
    raise ValueError("Guarda la clave privada fuera de la carpeta del plugin")
key = serialization.load_pem_private_key(key_path.read_bytes(), password=None)
if not isinstance(key, Ed25519PrivateKey):
    raise TypeError("Se necesita una clave Ed25519")
manifest = json.loads((plugin_dir / "plugin.json").read_text(encoding="utf-8"))
if not re.fullmatch(r"[a-z0-9][a-z0-9_-]{1,63}", manifest["plugin_id"]):
    raise ValueError("Identificador de plugin inválido")
out_vcp = out_dir / f"{manifest['plugin_id']}.vcp"

files = [
    (p, p.relative_to(plugin_dir).as_posix())
    for p in sorted(plugin_dir.rglob("*"))
    if p.is_file() and not p.is_symlink() and not p.samefile(key_path)
    and "__pycache__" not in p.parts
    and p.suffix != ".pyc"
    and ".git" not in p.parts
    and p not in (plugin_dir / "SHA256SUMS", plugin_dir / "SHA256SUMS.sig", plugin_dir / "SHA256SUMS.pub")
    and p.suffix != ".vcp"
]

public = key.public_key()
spki = serialization.PublicFormat.SubjectPublicKeyInfo
pem = public.public_bytes(serialization.Encoding.PEM, spki)
print("Huella del editor", hashlib.sha256(public.public_bytes(serialization.Encoding.DER, spki)).hexdigest())
checksums = [f"{hashlib.sha256(pem).hexdigest()}  SHA256SUMS.pub"]
with zipfile.ZipFile(out_vcp, "w", compression=zipfile.ZIP_DEFLATED) as zf:
    zf.writestr("SHA256SUMS.pub", pem)
    for path, rel in files:
        data = path.read_bytes()
        checksums.append(f"{hashlib.sha256(data).hexdigest()}  {rel}")
        zf.writestr(rel, data)
    inventory = ("\n".join(checksums) + "\n").encode()
    zf.writestr("SHA256SUMS", inventory)
    zf.writestr("SHA256SUMS.sig", key.sign(inventory))

print(f"Paquete generado: {out_vcp} ({out_vcp.stat().st_size} bytes)")
PY
```

## Paneles de la barra superior e incorporación automática desde 1.16.0

Si el módulo exporta `renderDrawer(id, host, ctx)`, el núcleo reserva 48 px de ancho para su botón. En `mountTopbarWidget`, llama a `ctx.openDrawer()` durante un clic del usuario. El núcleo abre un diálogo con el nombre declarado del widget y crea un marco separado. Desde ese marco, `ctx.navigateTo(page, focus)` abre una página declarada. Usa un identificador opaco de 32 dígitos hexadecimales en minúsculas o una cadena vacía. La página recibe `ctx.pageData?.focus` de forma transitoria. Valida su pertenencia al perfil como en cualquier otra consulta.

Con `library.import.background`, el núcleo solicita un vídeo mediante `sdk.import.poll` con perfil 0 y cuerpo vacío. El servicio devuelve un objeto vacío o los campos `id`, `profile`, `media_item_id`, `asset_id`, `sha256`, `season` y `episode`. Los dos identificadores opacos son de 32 dígitos hexadecimales. Temporada y episodio son nulos para películas. El núcleo comprueba el perfil adulto, las restricciones parentales y el destino. Lee el vídeo completo mediante el protocolo de archivos del perfil y confirma mediante `sdk.import.report` con el mismo `id` y un `result` de `done`, `file`, `target`, `storage` o `invalid`. Solo `done` acredita el registro local. En una importación manual, si el manifiesto declara la opción, el núcleo envía `sdk.import.committed` al perfil correspondiente con el identificador de archivo, la huella y el destino. Se conserva el original. La sincronización híbrida es independiente.
