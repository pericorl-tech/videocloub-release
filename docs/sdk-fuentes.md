# SDK v1 · Fuentes para servicios autorizados

Declarar y conceder `service.invoke` y `library.catalog`. Para bytes añadir `library.source.read` (requiere ambos). Tras una llamada normal exitosa de `context.service(action,payload)` en Python desde un perfil adulto autorizado o la instalación sin perfiles, el core inicia o renueva por defecto 12 horas de consultas para ese plugin, revisión y perfil. No hace falta mantener abierta la web. Reiniciar el core o revocar invalida el canal. El catálogo aplica la política parental **bloqueada**, incluso si había un desbloqueo temporal.

El servicio externo debe usar la misma cuenta del sistema que el núcleo. En Linux se comprueba el UID mediante SO_PEERCRED. En Windows se comprueba el propietario de la canalización. Sigue las [reglas de aislamiento del canal](desarrollo-plugins.md#5-servicio-auxiliar-opcional). El núcleo admite hasta ocho canales activos, uno por pareja de plugin y perfil. La autorización del servicio continúa al cerrar la sesión web. Se cancela si desaparece el perfil adulto, cambia el modo de perfiles, se desactiva o actualiza el plugin, se rotan sus permisos o se apaga el núcleo. Los identificadores de fuente sólo sirven en ese canal. No conserves copias más allá del uso autorizado.

Se reutiliza el canal de `service.invoke` y su sobre v1 con `profile_id` y `revision`. Desde VideoCloub 1.9.0, un [servicio incluido](desarrollo-plugins.md#servicio-incluido-en-el-vcp) recibe las solicitudes en serie por stdin y responde por stdout. Cada mensaje ocupa una línea JSON UTF-8 con LF. Un servicio externo debe atender conexiones concurrentes, una por intercambio (en Windows, un mensaje por solicitud). Sólo el core conecta. El servicio nunca debe aceptar acciones sdk.* desde usuarios ni reenviar consultas arbitrarias de UI. Mantener colas separadas por plugin, revisión y perfil.

* El core envía action `sdk.sources.poll` con payload `{"permissions":["library.catalog","library.source.read"],"expires_in":43200,"reply":null}`. permissions enumera los permisos de fuentes concedidos. expires_in son segundos restantes.
* El servicio puede esperar hasta 2 segundos y responde `{"result":null}` si no hay trabajo o `{"result":{"id":"a1","operation":"library.catalog","args":{"after":0,"limit":50}}}`. id ASCII alfanumérico, guion o guion bajo, 1–64 caracteres. Una petición por respuesta, máximo 8192 bytes con sobre y LF.
* El siguiente poll lleva en reply `{"id":"a1","result":{"items":[...],"next_after":null}}` o `{"id":"a1","error":"unavailable"}`. Un fallo de transporte puede perder respuestas. Reintentar con otro id. Admitir hasta 4 MiB por poll. No hay token, ni puerto nuevo ni llamadas entrantes al núcleo.
* after entero inicial 0 y limit de 1 a 50, ambos opcionales. Una fila por fuente disponible en orden de inventario, repetir con next_after hasta null incluso en páginas vacías. Agrupar por media_item_id. Campos de cada fila (ejemplo con opcionales nulos)
```json
{"video_file_id":42,"media_item_id":23,"media_type":"movie","title":"Ejemplo","original_title":null,"year":2024,"tmdb_id":null,"imdb_id":null,"synopsis":null,"genres":[],"age_rating_es":"TP","runtime_minutes":95,"episode_id":null,"season":null,"episode":null,"episode_title":null,"source_id":"...","size":12345678,"format":"mp4","storage_location":"local","resolution_label":"1080p","duration_seconds":5700}
```
* Cada fila puede incluir `justwatch_id` (texto), `poster_url`, `backdrop_url`, `justwatch_url`, `trailer_url`, `cast`, `directors`, `countries` (listas de nombres), `tmdb_rating`, `imdb_rating`, `imdb_votes` y los datos `episode_synopsis`, `episode_air_date`, `episode_runtime_minutes` y `episode_still_url`. Las imágenes se limitan a HTTPS en `image.tmdb.org`, `images.justwatch.com` y `static.tvmaze.com/uploads/images/`. Sólo se admiten enlaces públicos de JustWatch y tráileres de YouTube. Se excluyen credenciales y parámetros arbitrarios.
* `video_file_id` es un entero positivo opcional para relacionar metadatos con la fila del inventario local. Se mantiene entre sesiones y revisiones mientras exista esa fila. Puede faltar en versiones anteriores del núcleo y puede cambiar si se elimina y vuelve a indexar el archivo. Para leer rangos se requiere siempre el `source_id` vigente. Trata ese valor como opaco, sin extraer su prefijo.
* `format` distingue los contenedores que ffprobe agrupa. Para la familia `mov`, los archivos `.mp4` y `.m4v` se anuncian como `mp4`. Para la familia `matroska`, los archivos `.webm` y `.mkv` se anuncian como `webm` y `mkv`, respectivamente. Los demás conservan el formato del inventario, incluidos los `.mov`. Esta distinción sólo afecta al catálogo del SDK.
* storage_location es local, hybrid o cloud_only. source_id es texto opaco, volver a catalogar si caduca. Para leer enviar `{"result":{"id":"a2","operation":"library.source.read","args":{"source_id":"...","offset":0,"length":524288}}}`. offset desde cero, length 1–524288, sin exceder size. reply.result contiene `{"data_b64":"..."}` con exactamente esos bytes en base64 estándar. Un error no revela si la fuente existe.

Para `cloud_only`, el origen puede conservar hasta 8 MiB en 64 ventanas como máximo por autorización, para una sola fuente a la vez. Reutiliza rangos solapados y prioriza cabecera e índices. Las ventanas caducan en 15 segundos, o en 120 segundos para los extremos del archivo y las lecturas pequeñas de índice. El núcleo las purga incluso durante los sondeos sin trabajo. La lectura adelantada se limita a 2 MiB por apertura. Cada respuesta sigue limitada a 512 KiB y se revalida antes y después de leer, aunque se encuentre en memoria. Al cambiar de fuente de nube, perder la autorización o detectar un error, se descartan los datos. No se usa la caché compartida ni se escriben archivos en disco.

## Fichas externas en Biblioteca

El permiso **opcional** `library.project` permite ofrecer archivos en la biblioteca nativa. Requiere un editor de confianza, un servicio independiente vinculado al activarlo y los permisos `service.invoke`, `playback.register` y `playback.external`. No concede lectura de los títulos propios. Es independiente del canal de fuentes y de `library.background`. Se aplican las restricciones administrativas de los plugins, la sesión adulta si hay perfiles y el desbloqueo parental para contenido externo cuando está activa la política.

El núcleo envía la acción interna `sdk.library.list` con el perfil y revisión habituales. El servicio debe limitar la respuesta a los activos de ese perfil y responder desde su índice. Ejemplo del intercambio con una serie

```json
{"action":"sdk.library.list","payload":{"after":0,"limit":20},"version":1,"plugin_id":"ejemplo","profile_id":1,"revision":"…"}
{"result":{"items":[{"asset_id":"version_2","origin_id":"origen_1","media_item_id":81,"media_type":"series","title":"El puerto","tmdb_id":123,"justwatch_id":"ts456","season":1,"episode":2,"episode_title":"El faro","age_rating_es":"7","source_label":"Edición 2","format":"mp4","size":56000000}],"next_after":null}}
```

* Una fila por archivo con los campos públicos planos de `library.catalog`. Son obligatorios `title`, `media_type` (`movie` o `series`) y un `asset_id` estable y único por activo del servicio, ASCII de 1 a 96 letras, dígitos, guiones o guiones bajos. Las series requieren `season` desde cero y `episode` desde uno. No enviar rutas, claves ni `source_id`. La interfaz usa `source_label` como etiqueta opcional.
* El cursor `next_after` es un entero creciente menor que 2⁶³ o `null` al terminar. Mantener el orden estable. Se admiten páginas menores para cumplir el máximo de 256 KiB por respuesta. El núcleo limita cada servicio a 100 páginas de 20 filas y cada consulta a 8 MiB de filas y un presupuesto de 5 s. Descarta las respuestas incompletas sin ocultar el inventario propio.
* Se agrupan las coincidencias de `tmdb_id` (entero positivo) o `justwatch_id` (texto) del mismo tipo. Si hay contradicciones se descarta la fila. Sin esos identificadores se agrupan únicamente los archivos del mismo servicio con igual `origin_id` opaco y `media_item_id` entero positivo. El título por sí solo nunca identifica una obra. En series se distingue cada pareja de temporada y episodio. La ficha y los archivos propios tienen prioridad.
* Las consultas de películas y series aplican búsqueda, filtros, orden y paginación a la unión. Las fichas y archivos proyectados se resuelven al consultar, sin escribir en el inventario, sin acciones de disco y sin reexportarlos por `library.catalog`. Sus identificadores de interfaz no sirven como identificadores de inventario.
* El reproductor nativo envía `POST /api/v1/library/projected/<ref>/playback` con `{}`. El núcleo vuelve a consultar el catálogo y registra el activo mediante el mecanismo de reproducción externa. El navegador recibe el ticket habitual. El servicio debe retirar el activo de la lista e invalidar de inmediato `sdk.asset.describe` y `sdk.asset.read` al perder acceso, también para los flujos en curso. Cambiar permisos o revisión invalida las referencias previas.

## Servicio en segundo plano

Declara `library.background` en `permissions.optional`. Requiere conceder también `service.invoke`, `service.lifecycle` y `library.catalog`. La lectura de bytes sigue requiriendo `library.source.read`. El arranque sigue necesitando una invocación autorizada. Con este permiso el núcleo renueva el canal sin límite de 12 horas mientras sigan vigentes el perfil adulto (o el modo sin perfiles), la revisión y las autorizaciones. Los sondeos continúan aunque no haya trabajo. Ejemplo de payload

```json
{"permissions":["library.background","library.catalog","library.source.read"],"background":true,"expires_in":60,"reply":null}
```

El servicio debe renovar su plazo de actividad con cada sondeo, detener el acceso si dejan de llegar durante `expires_in` segundos y atender las revocaciones de inmediato. El plazo en segundo plano es de 60 segundos. Sin la concesión se omite `background` y sigue vigente el plazo ordinario de 12 horas. Un reinicio del núcleo exige volver a iniciar el canal.

## Reproducción externa

Conceder además `playback.register` y `playback.external`. Enviar operación SDK `playback.register` con sólo `{"asset_id":"abc"}`. Rigen las mismas acciones sdk.asset.describe/read, URL, sesión y caducidad de v1. Se requiere acceso parental completo al no existir ficha local con clasificación verificada. No se crean fichas en el catálogo nativo.

Para AVI externo completo, responde a `sdk.asset.describe` con `{"size":12345678,"format":"avi","complete":true}`. Sirve los bytes originales con `sdk.asset.read` en bloques de hasta 128 KiB. El tamaño y los rangos del registro corresponden al original. El núcleo usa FFmpeg para enviar MP4 fragmentado progresivo con vídeo H.264 y audio AAC cuando existe audio. La URL responde con HTTP 200 y `Accept-Ranges: none`, incluso si el reproductor pide un rango. La URL original empieza al principio. No se admite importar AVI.

### Búsqueda temporal en AVI

Para un AVI indexado añade `duration_seconds` en cada respuesta de `sdk.asset.describe`. Ejemplo

```json
{"size":1430650880,"format":"avi","complete":true,"duration_seconds":5423.625}
```

La duración debe ser un número finito mayor que cero y de hasta 86400 segundos, estable para el mismo activo. Si se desconoce, omite el campo o envía `null`. En ese caso se conserva el reproductor progresivo anterior. Los demás formatos conservan sus controles y su transporte.

Con duración, `playback.register` añade `seekable: true` y `duration_seconds` al resultado. El plugin sigue llamando a `ctx.play(result.url)`. El reproductor del host puede avanzar o retroceder diez segundos y saltar a una posición de la barra con el ratón, el tacto o el teclado. Conserva pausa y volumen y muestra el tiempo absoluto. El servicio debe aceptar solicitudes de lectura en cualquier orden, incluidas cabecera, índice y rangos a partir de un fotograma clave.

Al abrir el reproductor, el host intercambia el ticket vigente por una sesión privada mediante `POST /api/v1/plugins/<id>/playback/<ticket>/session`. Sólo el host recibe su URL. Cada salto solicita el MP4 desde la posición absoluta `start` en segundos, con hasta tres decimales y un número `seq` creciente. Se cancela la conversión anterior y se rechazan solicitudes obsoletas. Cerrar el reproductor invalida la sesión con `DELETE /api/v1/plugins/<id>/playback/<sesión>/session`. El iframe no recibe esta URL y no tiene que gestionar los saltos.

En cada salto FFmpeg busca en el AVI antes de decodificar. Sólo puede solicitar los bytes del activo mediante una URL aleatoria efímera en 127.0.0.1 generada por el núcleo. El servicio nunca proporciona una ruta ni una URL. Durante el salto, el lector HTTP puede volver a servir al mismo proceso hasta 2 MiB de bytes recientes ya recibidos, durante un máximo de 15 segundos por bloque. Revalida el permiso en cada entrega. Cada nuevo bloque de hasta 128 KiB requiere `sdk.asset.read`. Esta ventana no se comparte entre procesos, saltos ni sesiones. Se limita la lectura inicial del salto a 16 MiB de entrada nueva antes de producir los primeros 4 KiB de salida. Las relecturas internas de FFmpeg no consumen ese presupuesto. El lector admite tres conexiones activas por conversión. Si las tres están ocupadas, espera hasta diez segundos por una plaza sin crear un hilo adicional. Una cancelación interrumpe la espera y las conexiones abandonadas se descartan antes de solicitar más datos. Los archivos sin índice válido o con índices que excedan ese presupuesto pueden fallar al buscar.

La URL caduca a los 900 segundos para abrir conexiones nuevas. Una sesión AVI iniciada a tiempo puede continuar hasta seis horas desde su apertura. Los saltos no prolongan ese plazo. El núcleo sigue comprobando revisión, permisos, sesión del perfil y acceso parental. Si caduca el desbloqueo con una restricción activa, el flujo se interrumpe. La autorización de segundo plano del catálogo no amplía la sesión de reproducción.

Se requiere FFmpeg con `libx264` y AAC. El proceso recibe el AVI por entrada estándar al empezar desde cero o por rangos locales al saltar y entrega MP4 por salida estándar, sin archivos temporales. Se aplica el límite compartido `player.max_concurrent_transcode_sessions`, con vídeo de hasta 1280 × 720 y un máximo de 32 GiB tanto para la entrada como para la salida. El arranque desde cero admite 30 segundos. Un salto puede tardar hasta 75 segundos si se siguen recibiendo datos, con un máximo de 30 segundos sin progreso. Después se aplica `player.hls_idle_timeout_sec` en caso de inactividad. Si se desconecta el cliente, se cierra la conversión.

## Compatibilidad y pruebas

El canal sólo se inicia al conceder explícitamente `library.catalog` y completar una invocación del servicio. Los límites de mensajes del resto del SDK permanecen vigentes. La lectura comprueba el identificador de fuente, el rango, la política parental y el origen en cada solicitud. Las referencias compartidas, los vídeos de bibliotecas privadas y las fichas sin archivo propio quedan fuera del catálogo. La recuperación de Drive conserva las referencias virtuales `shared://` de tipo `shared_cloud` y las ignora al comprobar si hay archivos propios.

Si un instalador antiguo modificó `plugin.json`, la comprobación de integridad impide la activación. En Ajustes → Plugins, sube un paquete firmado del mismo identificador con una versión superior y vuelve a autorizar los permisos. Se conservan los datos privados. No edites el manifiesto instalado ni el inventario firmado.

Para repetir las regresiones en Linux con las herramientas del proyecto ya disponibles, ejecuta desde la raíz en Bash

```bash
PYTHONPATH=src python -m pytest -q tests/backend/test_{videocloub_pl07_plugins,plugin_ed25519_signing,cloud_storage_gdrive_relay,cloud_encryption_and_chunking,spr005_hls,spr000_import_graph}.py
node --test tests/frontend/private-libraries-and-plugins.test.mjs
```

La suite cubre el ejemplo de terceros, el proceso aislado, las autorizaciones, el socket Unix, el cambio de revisión, la caducidad, el control parental, la reproducción por rangos, la recuperación simulada con vídeo cifrado por bloques y el iframe. En Windows x64, `tests/windows/test_sdk_operations.py` comprueba la canalización y el proceso LPAC.
