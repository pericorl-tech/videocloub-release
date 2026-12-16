# SDK v1 · Fuentes para servicios autorizados

Declarar y conceder `service.invoke` y `library.catalog`. Para bytes añadir `library.source.read` (requiere ambos). Tras una llamada normal exitosa de `context.service(action,payload)` en Python desde un perfil adulto autorizado o la instalación sin perfiles, el core inicia o renueva 12 horas de consultas para ese plugin, revisión y perfil. No hace falta mantener abierta la web. Reiniciar el core o revocar invalida el canal. El catálogo aplica la política parental **bloqueada**, incluso si había un desbloqueo temporal.

El servicio externo debe usar la misma cuenta del sistema que el núcleo. En Linux se comprueba el UID mediante SO_PEERCRED. En Windows se comprueba el propietario de la canalización. Sigue las [reglas de aislamiento del canal](desarrollo-plugins.md#5-servicio-auxiliar-opcional). El núcleo admite hasta ocho canales activos, uno por pareja de plugin y perfil. La autorización del servicio continúa al cerrar la sesión web. Se cancela si desaparece el perfil adulto, cambia el modo de perfiles, se desactiva o actualiza el plugin, se rotan sus permisos o se apaga el núcleo. Los identificadores de fuente sólo sirven en ese canal. No conserves copias más allá del uso autorizado.

Se reutiliza el canal de `service.invoke` y su sobre v1 con `profile_id` y `revision`. Desde VideoCloub 1.9.0, un [servicio incluido](desarrollo-plugins.md#servicio-incluido-en-el-vcp) recibe las solicitudes en serie por stdin y responde por stdout. Cada mensaje ocupa una línea JSON UTF-8 con LF. Un servicio externo debe atender conexiones concurrentes, una por intercambio (en Windows, un mensaje por solicitud). Sólo el core conecta. El servicio nunca debe aceptar acciones sdk.* desde usuarios ni reenviar consultas arbitrarias de UI. Mantener colas separadas por plugin, revisión y perfil.

* El core envía action `sdk.sources.poll` con payload `{"permissions":["library.catalog","library.source.read"],"expires_in":43200,"reply":null}`. permissions enumera los permisos de fuentes concedidos. expires_in son segundos restantes.
* El servicio puede esperar hasta 2 segundos y responde `{"result":null}` si no hay trabajo o `{"result":{"id":"a1","operation":"library.catalog","args":{"after":0,"limit":50}}}`. id ASCII alfanumérico, guion o guion bajo, 1–64 caracteres. Una petición por respuesta, máximo 8192 bytes con sobre y LF.
* El siguiente poll lleva en reply `{"id":"a1","result":{"items":[...],"next_after":null}}` o `{"id":"a1","error":"unavailable"}`. Un fallo de transporte puede perder respuestas. Reintentar con otro id. Admitir hasta 4 MiB por poll. No hay token, ni puerto nuevo ni llamadas entrantes al núcleo.
* after entero inicial 0 y limit de 1 a 50, ambos opcionales. Una fila por fuente disponible en orden de inventario, repetir con next_after hasta null incluso en páginas vacías. Agrupar por media_item_id. Campos de cada fila (ejemplo con opcionales nulos)
```json
{"video_file_id":42,"media_item_id":23,"media_type":"movie","title":"Ejemplo","original_title":null,"year":2024,"tmdb_id":null,"imdb_id":null,"synopsis":null,"genres":[],"age_rating_es":"TP","runtime_minutes":95,"episode_id":null,"season":null,"episode":null,"episode_title":null,"source_id":"...","size":12345678,"format":"mp4","storage_location":"local","resolution_label":"1080p","duration_seconds":5700}
```
* `video_file_id` es un entero positivo opcional para relacionar metadatos con la fila del inventario local. Se mantiene entre sesiones y revisiones mientras exista esa fila. Puede faltar en versiones anteriores del núcleo y puede cambiar si se elimina y vuelve a indexar el archivo. Para leer rangos se requiere siempre el `source_id` vigente. Trata ese valor como opaco, sin extraer su prefijo.
* `format` distingue los contenedores que ffprobe agrupa. Para la familia `mov`, los archivos `.mp4` y `.m4v` se anuncian como `mp4`. Para la familia `matroska`, los archivos `.webm` y `.mkv` se anuncian como `webm` y `mkv`, respectivamente. Los demás conservan el formato del inventario, incluidos los `.mov`. Esta distinción sólo afecta al catálogo del SDK.
* storage_location es local, hybrid o cloud_only. source_id es texto opaco, volver a catalogar si caduca. Para leer enviar `{"result":{"id":"a2","operation":"library.source.read","args":{"source_id":"...","offset":0,"length":524288}}}`. offset desde cero, length 1–524288, sin exceder size. reply.result contiene `{"data_b64":"..."}` con exactamente esos bytes en base64 estándar. Un error no revela si la fuente existe.

## Reproducción externa

Conceder además `playback.register` y `playback.external`. Enviar operación SDK `playback.register` con sólo `{"asset_id":"abc"}`. Rigen las mismas acciones sdk.asset.describe/read, URL, sesión y caducidad de v1. Se requiere acceso parental completo al no existir ficha local con clasificación verificada. No se crean fichas en el catálogo nativo.

## Compatibilidad y pruebas

El canal sólo se inicia al conceder explícitamente `library.catalog` y completar una invocación del servicio. Los límites de mensajes del resto del SDK permanecen vigentes. La lectura comprueba el identificador de fuente, el rango, la política parental y el origen en cada solicitud. Las referencias compartidas, los vídeos de bibliotecas privadas y las fichas sin archivo propio quedan fuera del catálogo. La recuperación de Drive conserva las referencias virtuales `shared://` de tipo `shared_cloud` y las ignora al comprobar si hay archivos propios.

Si un instalador antiguo modificó `plugin.json`, la comprobación de integridad impide la activación. En Ajustes → Plugins, sube un paquete firmado del mismo identificador con una versión superior y vuelve a autorizar los permisos. Se conservan los datos privados. No edites el manifiesto instalado ni el inventario firmado.

Para repetir las regresiones en Linux con las herramientas del proyecto ya disponibles, ejecuta desde la raíz en Bash

```bash
PYTHONPATH=src python -m pytest -q tests/backend/test_{videocloub_pl07_plugins,plugin_ed25519_signing,cloud_storage_gdrive_relay,cloud_encryption_and_chunking,spr000_import_graph}.py
node --test tests/frontend/private-libraries-and-plugins.test.mjs
```

La suite cubre el ejemplo de terceros, el proceso aislado, las autorizaciones, el socket Unix, el cambio de revisión, la caducidad, el control parental, la reproducción por rangos, la recuperación simulada con vídeo cifrado por bloques y el iframe. En Windows x64, `tests/windows/test_sdk_operations.py` comprueba la canalización y el proceso LPAC.
