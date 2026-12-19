# Manual de Usuario de VideoCloub

> **Versión cubierta:** VideoCloub `v1.4.x`
> **Interfaz:** Aplicación web adaptable (*móvil, tablet, ordenador y Smart TV*).

---

## 1. ¿Qué es VideoCloub y para qué sirve?

**VideoCloub** es una plataforma autónoma de **mediateca personal y doméstica** que instalas en tu propio equipo (un PC con Ubuntu o Windows, un mini servidor o una Raspberry Pi 4/5) para organizar, descubrir y reproducir tus películas y series desde cualquier dispositivo de tu red local.

A diferencia de los servicios comerciales cerrados, VideoCloub:
- **Es 100 % tuyo y privado:** tus archivos, tu historial de visionado y tus credenciales permanecen en tu equipo sin cuentas obligatorias en servidores externos.
- **Funciona incluso sin Internet:** tu biblioteca local, tus fichas ya catalogadas y la reproducción en tu red doméstica siguen operando 24/7 aunque caiga tu conexión a Internet.
- **No recodifica el vídeo:** reproduce tus archivos en navegadores y televisores de forma ligera y eficiente manteniendo la calidad original de imagen.
- **Protege a toda la familia:** incorpora perfiles individuales y control parental basado en la clasificación oficial por edades en España (`TP`, `7`, `12`, `16`, `18`, `X`, `NR`) protegido por PIN.
- **Escala con almacenamiento híbrido cifrado:** si te quedas sin espacio en disco, puedes conectar tu propia nube personal (Google Drive, OneDrive, MEGA, S3 o WebDAV) con cifrado de extremo a extremo y recuperación mediante frase de 24 palabras (BIP-39).
- **Crece contigo mediante plugins de terceros (`.vcp`):** el núcleo de VideoCloub es limpio, rápido y estrictamente doméstico, pero **sus posibilidades se amplían enormemente instalando plugins externos** (oficiales o de la comunidad) directamente desde la interfaz web, sin tocar la consola ni reiniciar el servidor.

---

## 2. Primer arranque y configuración inicial

Si aún no has instalado VideoCloub, sigue primero la **[Guía de Instalación](guia-instalacion.md)**.

### 2.1 Acceder a la aplicación

Una vez arrancado el servicio, abre tu navegador web en:
- **En el mismo equipo:** `http://127.0.0.1:8765`
- **Desde otro dispositivo de tu red local:** `https://<IP-DEL-EQUIPO>:8765`

### 2.2 Asistente de bienvenida

En una instalación nueva puedes configurar la biblioteca o elegir **Omitir y usar valores por defecto** para explorar el catálogo. Si el servidor ya tiene carpetas configuradas mediante el asistente, otros navegadores pueden entrar directamente.

1. En **Carpetas**, pulsa **Explorar** para elegir una carpeta del servidor o escribe las rutas, una por línea. **Comprobar** verifica que el servidor puede leerlas sin guardar cambios.
2. En **Reproducción e IA**, deja el perfil automático o abre las opciones avanzadas. Puedes permitir la IA y proteger los cambios con una clave administrativa.
3. Revisa el resumen y pulsa **Guardar y buscar vídeos**. Se abrirá la Biblioteca y se revisarán las carpetas. Si algún disco falla, pulsa **Revisar carpetas**.

### 2.3 Acceso de administración (Token)

El token administrativo es **opcional** en las redes de confianza y viene desactivado por defecto. Sin él, los equipos de esas redes pueden administrar VideoCloub, salvo las restricciones de los perfiles familiares que tengas activas. Limita las redes de confianza en **Ajustes → Opciones avanzadas**. Si compartes la red con otras personas, puedes exigir la clave de administración con `security.require_admin_token`.

HTTPS cifra la conexión. La clave administrativa controla quién puede realizar cambios. Para verificar el certificado de la red local, consulta la [guía de instalación](guia-instalacion.md#certificado-para-la-red-local).

---

## 3. Recorrido por la interfaz y funciones principales

La barra de navegación principal (superior en escritorio y barra inferior en móvil) da acceso a las cuatro grandes áreas del núcleo:

```text
[ Biblioteca ]   [ Descubrir ]   [ IA ]   [ Ajustes ]   (+ vistas de tus Plugins activos)
```

### 3.1 Descubrir (`#/`) — Descubrimiento editorial

**Descubrir** es tu escaparate visual de estrenos, novedades y títulos destacados en España (`es_ES`):
- Filtra por **películas** o **series**, por **plataforma de streaming**, género o clasificación por edades.
- Haz clic en cualquier carátula para abrir su **Ficha unificada**, donde verás sinopsis, año, puntuación, temporadas/episodios, disponibilidad en tus plataformas y si ya forma parte de tu biblioteca local.
- Si tienes plugins activos que aportan acciones contextuales, sus botones aparecerán integrados de forma natural dentro de cada ficha.

### 3.2 Biblioteca (`#/biblioteca`) — Tu mediateca local e híbrida

La **Biblioteca** reúne todo el contenido multimedia disponible en tus carpetas locales y en tu almacenamiento híbrido:
- **Escaneo incremental:** VideoCloub detecta automáticamente nuevos archivos de películas y series, identifica temporadas y episodios y analiza sus pistas técnicas (códec de vídeo, pistas de audio y subtítulos) mediante `ffprobe`.
- **Lanzar escaneo manual:** pulsa el icono **Actualizar biblioteca** junto a **Espacio** después de copiar vídeos. Si la biblioteca está vacía, usa **Buscar vídeos nuevos**.
- **Búsqueda y filtros rápidos:** busca por título y filtra por resolución, tipo de audio o ubicación. Al borrar la búsqueda y quitar los filtros volverás a ver **Continuar viendo**.
- **Borrado seguro:** si decides eliminar un archivo desde una ficha (requiere permisos de administrador y confirmación explícita), la operación queda auditada y confinada estrictamente a tus raíces configuradas.

### 3.3 Reproducción en cualquier pantalla

VideoCloub adapta la entrega del vídeo automáticamente al dispositivo que uses:
- **Reproducción directa (`Range 206`):** cuando el navegador o reproductor soporta el formato nativamente, el vídeo arranca de forma instantánea.
- **Streaming HLS bajo demanda:** para contenedores como `.mkv` o pistas de audio `AC3`/`DTS`, VideoCloub remultiplexa al vuelo copiando la pista de vídeo intacta (`-c:v copy`, sin pérdida de calidad ni saturación de CPU) y adaptando únicamente el audio a `AAC` estéreo.
- **Subtítulos `WebVTT`:** selección de pistas de audio y subtítulos directamente desde el reproductor.
- **Progreso sincronizado:** VideoCloub recuerda automáticamente el punto exacto donde dejaste cada película o episodio para retomarlo después desde otro dispositivo.
- **Smart TVs (DLNA):** en la misma red local, muchos televisores pueden detectar tu biblioteca de VideoCloub mediante descubrimiento DLNA/SSDP.

### 3.4 Perfiles y Control Parental

En **Ajustes → Perfiles** y **Ajustes → Control parental** puedes adaptar VideoCloub para toda la casa:
- **Perfiles independientes:** cada miembro de la familia mantiene su propio historial y progreso de visionado.
- **Perfiles infantiles / restringidos:** ocultan automáticamente contenido por encima del límite de edad configurado y bloquean el acceso a ajustes administrativos y vistas de plugins no autorizadas para menores.
- **Clasificación oficial española:** `TP` (Todos los públicos), `7`, `12`, `16`, `18`, `X` y `NR` (No recomendada/sin calificar).
- **Protección por PIN:** cambia o verifica el PIN de desbloqueo adulto desde **Ajustes → Control parental**. Si alguna vez olvidas el PIN, puedes restablecerlo localmente desde la terminal con `videocloub profiles reset-pin`.

### 3.5 Almacenamiento Híbrido Cifrado (`#/almacenamiento`)

Por defecto, VideoCloub funciona en modo **100 % local** sin necesidad de ninguna nube. Cuando quieras ampliar capacidad o respaldar tu biblioteca fuera de casa:

1. Ve a **Biblioteca → Espacio → Conectar nube** y conecta uno de los **5 proveedores compatibles**:
   - **Google Drive**
   - **Microsoft OneDrive**
   - **MEGA**
   - **Almacenamiento compatible con S3** (AWS S3, Backblaze B2, Cloudflare R2, MinIO, Wasabi...)
   - **WebDAV** (Nextcloud, ownCloud, Koofr...)
2. **Cuota controlada:** fija un límite estricto de espacio para no superar nunca la capacidad contratada.
3. **Cifrado autenticado local:** antes de subir cualquier archivo, VideoCloub lo cifra en tu equipo (`AES-256-CTR` + `HKDF-SHA256`) y genera recibos criptográficos `SHA-256` verificables. Tu proveedor cloud nunca puede ver el contenido de tus archivos.
4. **Recuperación ante desastres (BIP-39):** VideoCloub genera una **frase semilla de 24 palabras** (estándar BIP-39) para tu clave maestra. Guárdala en un lugar seguro offline: con ella podrás recuperar el acceso a toda tu biblioteca cifrada incluso si pierdes el equipo original.

> [!CAUTION]
> **Guarda tu frase de recuperación BIP-39 (24 palabras) en un lugar seguro.** Como el cifrado es de conocimiento cero (*zero-knowledge*), nadie puede recuperar tus archivos cifrados en la nube si pierdes tanto el equipo como tu clave maestra/semilla.

### 3.6 Inteligencia Artificial opcional (Bóveda privada)

Abre **IA** en la barra principal o **Ajustes → Inteligencia artificial**. Elige una modalidad para comparar títulos y verificar el idioma del audio. Si todavía no tienes un modelo asignado, VideoCloub te propone la IA compartida. Confirma la activación para empezar.

| Modalidad | Funcionamiento |
|---|---|
| Solo en este dispositivo | Desactiva el envío de títulos y audio a la IA. La biblioteca activa por defecto la detección con variantes de español. El detector de Descargas se configura por separado. |
| IA compartida de VideoCloub | Piloto abierto para adultos. Pulsa **Comprobar acceso y activar** y confirma el alta de la instalación sin introducir una clave propia. Los títulos y cortes autorizados pasan por Cloudflare y Google Gemini. Todas las instalaciones comparten una cola con capacidad diaria limitada. |
| Mi cuenta de Gemini | Elige una cuenta guardada o crea una [clave de Gemini](https://aistudio.google.com/apikey). Pégala y pulsa **Comprobar y activar**. VideoCloub prueba un tono y una ficha ficticia, guarda la clave en la bóveda y asigna Decision 2 con Decision 1 de respaldo para ambas tareas. Las solicitudes van directamente a Google, sin pasar por la cola de VideoCloub. Se aplican los límites y precios de tu cuenta. Si antes solo configuraste el audio, vuelve a comprobar tu cuenta para activar los títulos. |

Para comparar títulos, revisa la ficha y las alternativas antes de pulsar **Enviar y puntuar**. El complemento necesita un permiso adicional para puntuar búsquedas automáticas en segundo plano. Si la espera supera el plazo de la búsqueda, se conserva el orden local. La verificación de audio de la biblioteca se reanuda cuando vuelve a haber capacidad.

En la modalidad compartida, usa solo títulos y audios que puedas compartir. Google puede usar las muestras para mejorar sus productos y someterlas a revisión humana. Evita contenido sensible, personal o confidencial. Para dejar de enviar datos a la IA, selecciona **Solo en este dispositivo** y guarda la modalidad.

El complemento usa el detector local si está activo. Cuando falta evidencia y has autorizado el envío, las modalidades en la nube permiten analizar cortes de hasta 20 segundos. Con cuenta propia se envían directamente a Google. Si cambias de proveedor con una revisión compartida pendiente, se intenta cancelar el turno anterior antes de enviar el audio. Los trabajos autorizados como exclusivamente locales se conservan locales.

Para continuar con la pestaña cerrada, en **Plugins** concede el permiso de verificación de audio en segundo plano al complemento gestionado de descargas. Se requiere también su permiso de IA, un perfil adulto y una verificación autorizada. Mantén VideoCloub en ejecución. Puedes revocar el permiso. Las cuentas, modelos personalizados, ajustes de títulos y límites anteriores siguen en **Opciones avanzadas**.

#### Verificar el idioma de archivos de la biblioteca

Al iniciar un servidor compatible sin una elección previa, VideoCloub prepara el detector con variantes de español en segundo plano (unos 490 MB en total). En **Ajustes → IA → IA local de la biblioteca** puedes consultar el progreso, elegir el detector básico o desactivarlo. La elección se conserva al reiniciar y actualizar. Funciona sin instalar el complemento de Descargas. Las aplicaciones empaquetadas ya incluyen el motor. Si ejecutas desde el código fuente con Python 3.12, instala también `onnxruntime==1.26.0` en ese entorno. Se necesitan FFmpeg y FFprobe.

- **Básico** descarga unos 88 MB. Silero detecta voz y VoxLingua107 identifica el idioma. Puede indicar español sin distinguir la variante.
- **Con variantes** añade unos 402 MB para Whisper Tiny y Voxlect. Intenta distinguir castellano y español latino. Si ya hay modelos compatibles de Descargas, se copian al directorio de la biblioteca tras verificar su contenido. Puedes desactivar el detector sin borrar los modelos.

Mientras se preparan los modelos, las verificaciones quedan en cola. Si la descarga se interrumpe, se reintenta al reiniciar el servidor. También puedes reintentarla en Ajustes. El audio sigue en el servidor durante la espera.

Elige **Solo en este dispositivo** y guarda la modalidad para mantener el audio en el servidor. Si utilizas la IA compartida o tu cuenta de Gemini, la confirmación de cada revisión indica el destino de las pistas dudosas. Sin detector local activo, la modalidad de Gemini seleccionada revisa directamente las pistas autorizadas.

En la ficha de una película o capítulo abre **Archivos vinculados → Verificar idioma** con un perfil adulto. Se analizan dos cortes de hasta 20 segundos por pista al 20 % y al 50 % del archivo local. Si hay dudas se comprueba otro al 80 %. Con el detector local activo solo las pistas que siguen sin resolverse pueden pasar a Gemini, que analiza dos cortes y, si hace falta, un tercero. La ficha muestra el idioma por pista y cuántas se revisaron localmente. El vídeo y sus etiquetas se conservan.

Puedes cerrar la pestaña o reiniciar VideoCloub. La revisión conserva los cortes ya comprobados y muestra el siguiente intento. Puedes cancelar desde la misma ficha. Cambiar de modalidad o de detector pausa la revisión hasta que recuperes los ajustes anteriores o canceles y confirmes una nueva. Si el archivo cambia, vuelve a revisarlo.

#### Detección automática de idioma en el equipo

Desde VideoCloub 1.16.0, los plugins compatibles pueden incluir un detector de voz e idioma en su servicio. Para usarlo en Linux, comprueba que tienes FFmpeg y FFprobe en `/usr/bin`. El instalador los prepara en sistemas con APT. En Windows, comprueba si el plugin requiere un servicio externo.

Abre **Ajustes → IA → IA local · Idioma del audio** para ver el estado del detector de tu perfil. También puedes buscar **IA local** en Ajustes. Pulsa **Configurar plugin** para abrir su panel. Durante la descarga, el estado se actualiza automáticamente. Si aparece **Audio no disponible**, sigue las indicaciones de la tarjeta y pulsa **Actualizar estado**. Consultar el estado no envía muestras ni activa proveedores de IA.

En **Ajustes → Plugins**, revisa el permiso **Enviar muestras de audio**. Puede ser necesario también para el análisis local y permite consultar al proveedor de audio si lo tienes configurado. En **Configurar** del plugin, activa la IA local para tu perfil y espera a que se descarguen y verifiquen los modelos. Elige un idioma y activa la verificación al programar la descarga.

Para mantener las muestras en el equipo, elige el modo exclusivamente local. Si el plugin selecciona el modo según los proveedores disponibles, deja el idioma del audio sin proveedor antes de programar la tarea. Los trabajos exclusivamente locales de un servicio integrado compatible pueden continuar con la pestaña cerrada. Si falta diálogo o la variante queda sin confirmar, revisa las pistas manualmente. Puedes desactivar la IA local en el mismo panel.

Para distinguir castellano y latino, activa la IA local y abre **Configurar plugin → Identificación local de idiomas**. Si aparece **Descargar y activar Voxlect**, esta opción experimental añade 402 MB. Si ya tenías Voxlect y ves **Actualizar filtro**, pulsa **Descargar Whisper Tiny · 41 MB**. Se conservan los pesos de Voxlect. La [ficha de Voxlect](https://huggingface.co/tiantiaf/voxlect-spanish-dialect-whisper-small) excluye el uso comercial.

En **Ajustes → IA** puedes comprobar que Whisper Tiny y Voxlect están disponibles. Whisper identifica el idioma sin transcribir el diálogo. Si reconoce español, Voxlect analiza el acento. La comprobación tiene prioridad baja y puede tardar varios minutos por pista en una Raspberry Pi 4. Las pistas dudosas quedan para revisión. **Desactivar Voxlect** conserva la detección básica de idiomas.

#### Gemini Decision para muchas consultas

El procedimiento avanzado permite elegir las tareas por separado. Los límites de la tabla corresponden a Google directo. La modalidad compartida utiliza una cola con un presupuesto diario común para títulos y audio. Para evitar la cola, selecciona **Mi cuenta de Gemini** en Ajustes y confirma la conexión.

1. Desde VideoCloub 1.15.1, abre **Ajustes → Inteligencia artificial**. En el paso 1 conecta **Google AI Studio** con tu [clave de API](https://aistudio.google.com/apikey). Puedes reutilizar una cuenta conectada. La clave permanece en la bóveda de VideoCloub.
2. En el paso 2, elige la cuenta si hay varias. Marca **Idioma del audio**, **Coincidencia de títulos** o ambas. Las funciones que ya tienen modelos se dejan sin marcar para proteger tus preferencias. Márcalas también si quieres sustituirlos.
3. Pulsa **Configurar Decision 2 y 1**. Revisa el aviso antes de confirmar. Para comprobar el audio se envía el mismo fragmento de 25 segundos de tu biblioteca a ambos modelos. Con la biblioteca vacía se usa la muestra integrada. Los títulos de la prueba son ficticios. Las consultas pueden generar costes. Si cancelas el aviso, no se envían las pruebas.
4. Si falla una prueba, se conservan los modelos anteriores. Comprueba la clave, la disponibilidad de los modelos y tu cuota antes de reintentar. Si ambas pruebas funcionan, verás `gemini-decision-2` como principal y `gemini-decision-1` como respaldo. Para deshacerlo, vuelve a elegir los modelos anteriores, selecciona **Sin asignar** o desactiva la IA.

| Límite local por modelo | Decision 2 | Decision 1 |
|---|---:|---:|
| Peticiones en 60 segundos | 200 | 200 |
| Tokens de entrada en 60 segundos | 50.000 | 50.000 |
| Peticiones por día del Pacífico | 20.000 | 20.000 |

Después de la primera prueba, abre **Ver consumo local por modelo** en el paso 2. Al abrir Ajustes se muestran las peticiones del día, las del último minuto y los tokens usados por cada modelo en esta instalación. Se incluyen las pruebas de configuración y las peticiones con error. Si Google no comunica el consumo de tokens, se conserva la estimación.

Las tres condiciones se cumplen a la vez. **Comprueba la [cuota activa de tu proyecto](https://aistudio.google.com/rate-limit)**. Google puede aplicar límites inferiores. El máximo diario general que fijes en VideoCloub y el ritmo del plugin también se respetan. Una pista larga puede agotar los tokens antes que el número de peticiones. El respaldo entra cuando es necesario. Las cuotas no se suman para enviar consultas en paralelo.

Un ejemplo práctico son tres cortes de audio de cada una de dos pistas. Si Decision 2 identifica los seis, Decision 1 no consume cuota. Si Decision 2 recibe un error en uno y el respaldo lo resuelve, solo ese corte llega a Decision 1. Sigue contando como una única muestra de esa pista.

#### Dónde obtener APIs de IA gratuitas (limitadas) o económicas

VideoCloub tiene un adaptador nativo para Gemini Decision y admite otros modelos mediante una API compatible con OpenAI. Cada función permite elegir un principal y un respaldo. Comprueba en tu cuenta la disponibilidad y el coste antes de enviar muestras.

| Proveedor | Tipo de acceso | Tareas compatibles en VideoCloub | Notas y límites habituales |
|---|---|---|---|
| **[Google AI Studio (Gemini API)](https://aistudio.google.com/)** | **Gratuito con límite** (RPM/RPD) | `audio_idioma` + `metadata_disambiguate` | Para un volumen alto recomendamos **Decision 2 + Decision 1** desde la misma cuenta. Verifica los límites de tu proyecto. |
| **[OpenRouter](https://openrouter.ai/)** | **Gratuito con límite** (modelos `:free`) + prepago | `metadata_disambiguate` (`:free`) y `audio_idioma` (modelos con audio) | Agrupa cientos de modelos bajo una sola API compatible con OpenAI. Los modelos `:free` tienen cuota diaria limitada. |
| **[Groq](https://console.groq.com/)** | **Gratuito con límite** (sin tarjeta) | `metadata_disambiguate` | Inferencia de texto ultrarrápida (Llama y modelos abiertos) con límites por minuto y día. |
| **[Mistral AI (La Plateforme)](https://console.mistral.ai/)** | **Gratuito con límite** (*Experiment*) | `metadata_disambiguate` | Plan gratuito experimental compatible con OpenAI con límites periódicos. |
| **[Cerebras](https://cloud.cerebras.ai/)** / **[SambaNova](https://cloud.sambanova.ai/)** | **Gratuito con límite** | `metadata_disambiguate` | Modelos abiertos de alta velocidad con cuota diaria/por minuto reducida, útiles como respaldo. |
| **[GitHub Models](https://github.com/marketplace/models)** | **Gratuito con límite** (cuenta GitHub) | `metadata_disambiguate` | Cuota diaria para pruebas personales con modelos pequeños y abiertos. |
| **[NanoGPT](https://nano-gpt.com/)** / **[Novita AI](https://novita.ai/)** / **[AIMLAPI](https://aimlapi.com/)** | **Prepago / créditos de prueba** | `metadata_disambiguate` y modelos con audio compatibles | Pasarelas multi-modelo compatibles con OpenAI ideales para pagar solo por lo que consumes. |
| **[Ollama](https://ollama.com/)** / **LM Studio** (Local o LAN) | **100 % gratuito y privado** (tu hardware) | `metadata_disambiguate` (y audio si el modelo local lo soporta) | Sin cuotas externas ni envío de datos fuera de casa (`http://<IP>:11434/v1`). |

> [!TIP]
> Para limitar el consumo, configura solo las funciones que necesites. Si utilizas un plugin, comprueba los datos que solicita y sus permisos antes de autorizarlo.

### 3.7 Copias de seguridad y mantenimiento

En **Ajustes → Copias de seguridad**:
- **Crear copia en caliente:** genera un paquete `.tar.gz` consistente de tu base de datos SQLite y tu configuración sin interrumpir la reproducción, acompañado de su huella `SHA-256`.
- **Restaurar copia verificada:** antes de sustituir nada, VideoCloub valida el checksum `SHA-256` y la integridad de la base de datos (`PRAGMA integrity_check`).
- **Exportar e importar ajustes:** útil para migrar tu configuración a otro equipo.

---

## 4. Amplía las posibilidades con Plugins de terceros (`.vcp`)

Una de las mayores fortalezas de VideoCloub es su **arquitectura extensible mediante plugins externos**.

Mientras el núcleo garantiza estabilidad, privacidad y bajo consumo para gestionar y reproducir tu mediateca personal, **los plugins de terceros multiplican lo que VideoCloub puede hacer**, permitiéndote añadir exactamente las capacidades que necesites sin sobrecargar el programa base:

- Nuevas vistas completas accesibles desde el menú principal (`Catálogo`, `Biblioteca`, ..., y las secciones de cada plugin).
- Botones y acciones integradas directamente dentro de las fichas de películas, series, temporadas y episodios.
- Widgets de estado rápido en la barra superior.
- Integraciones con servicios externos, metadatos personalizados o herramientas avanzadas de organización.
- Paneles de configuración propios dentro de **Ajustes → Plugins**.

### 4.1 Cómo instalar un plugin (`.vcp` o `.zip`)

Puedes instalar y autorizar plugins desde **Ajustes → Plugins** sin reiniciar VideoCloub.

1. Obtén el paquete del plugin (archivo **`.vcp`** o **`.zip`**) desde una fuente de confianza o tu propio entorno de desarrollo.
2. Abre VideoCloub y ve a **Ajustes → Plugins**.
3. **Arrastra y suelta** el archivo `.vcp` sobre el área de instalación (o haz clic para seleccionarlo desde tu equipo).
4. VideoCloub comprueba las rutas, el límite de 50 MiB, el manifiesto, el inventario de archivos y la firma Ed25519 cuando existe. Si la firma es inválida, rechaza el paquete. La primera instalación de un plugin SDK v1 queda desactivada hasta que la autorices.
5. Si aparece **Editor sin aprobar**, compara la huella SHA-256 con la que publica el desarrollador por otro canal. Para habilitar los permisos sensibles, pulsa **Confiar en este editor para este plugin**. La decisión se limita a ese identificador.
6. Revisa los permisos obligatorios, marca los opcionales que quieras conceder y pulsa **Autorizar y activar**. El código Python requiere Linux con Python 3 y libseccomp o Windows x64 con AppContainer de privilegios reducidos. Los perfiles infantiles no tienen acceso.
7. Para actualizar, sube una versión superior o pulsa **Actualizar** en **Actualizaciones**. La búsqueda automática de plugins SDK avisa y espera tu decisión. El paquete firmado debe conservar la misma clave. Los permisos disponibles aparecen marcados, incluidos los nuevos. Desmarca los opcionales que no quieras y pulsa **Autorizar, actualizar y activar**. **Cancelar** conserva la versión actual y sus permisos. **Retirar confianza** desactiva el plugin y elimina sus permisos.

**Importación automática opcional.** Si un plugin lo permite, puedes autorizar la incorporación de vídeos verificados a la biblioteca compartida, incluidos trabajos anteriores y futuros de perfiles adultos. Hace falta una carpeta local con espacio y permiso de escritura. Puedes retirar el permiso en **Ajustes → Plugins**. Con un servicio integrado, pulsa **Guardar permisos automáticos**. Los vídeos que ya están en la biblioteca se conservan.

**Servicio incluido en el plugin.** Desde VideoCloub 1.9.0 basta con subir un único paquete firmado. Si el editor es oficial o lo has aprobado para ese plugin, **Autorizar y activar** permite ejecutar su servicio con acceso a la red y a su carpeta privada. VideoCloub lo configura e inicia automáticamente. Al desactivar el plugin o retirarle la confianza, el servicio se detiene. La carpeta de datos se conserva incluso tras desinstalar el plugin.

Si ya habías configurado un servicio externo, VideoCloub sigue usándolo. Consulta [cómo cambiar al servicio incluido](guia-instalacion.md#requisitos-opcionales-para-plugins). Los datos de ambos servicios se guardan por separado.

**Paquetes sin firma o de editor sin aprobar.** El modo restringido permite autorizar la interfaz aislada de ese archivo concreto. Este modo bloquea el servicio incluido. Solo puedes usar un servicio externo instalado y configurado por separado. La excepción para servicios requiere que el plugin admita la revocación, que indiques las acciones permitidas y que aceptes el acceso a la actividad anterior del perfil. El servicio puede usar la red y el disco. Consulta la [guía del SDK](desarrollo-plugins.md#confianza-y-permisos).

**Al actualizar el núcleo**, los plugins antiguos incompatibles o con contenido alterado quedan desactivados. Obtén una versión compatible del desarrollador antes de volver a activarlos.

### 4.2 Gestionar, configurar y desinstalar plugins

Desde **Ajustes → Plugins** tienes control total sobre cada extensión:
- **Estado de salud independiente:** cada plugin reporta su propia salud sin afectar al estado global del núcleo de VideoCloub.
- **Activar / Desactivar en caliente:** desactiva un plugin temporalmente con un clic; sus rutas, menús y widgets desaparecen al instante y sus recursos se liberan limpiamente.
- **Configurar:** los plugins con opciones propias muestran su pestaña dedicada en la zona inferior de **Ajustes → Plugins**.
- **Desinstalar:** elimina completamente el paquete del plugin del directorio `${data_dir}/plugins/<id>/` junto con los datos privados y las credenciales de ese plugin en todos los perfiles. La biblioteca permanece intacta.

> [!WARNING]
> **Seguridad con plugins de terceros:** Un plugin `.vcp` puede ejecutar código backend en tu nodo de VideoCloub. Instala únicamente plugins procedentes de fuentes oficiales o desarrolladores en los que confíes, y verifica siempre su procedencia antes de subirlos.

---

## 5. Preguntas frecuentes (FAQ)

### ¿Puedo usar VideoCloub desde el móvil o la tablet?
Sí. La interfaz web es completamente adaptable (*responsive*, desde pantallas móviles de `360px` hasta monitores `4K`). Solo tienes que abrir `https://<IP-DE-TU-EQUIPO>:8765` en el navegador de tu móvil conectado al mismo Wi-Fi.

### ¿Puedo acceder a mi VideoCloub desde fuera de casa?
La forma más segura y sencilla recomendada es utilizar una VPN personal como **Tailscale** o **WireGuard** en tu servidor y tu móvil, y añadir el rango de tu red VPN (por ejemplo `100.64.0.0/10` para Tailscale) en **Ajustes → Opciones avanzadas → Redes de confianza**. Evita exponer el puerto `8765` directamente a Internet sin HTTPS ni VPN.

### ¿Qué pasa si desinstalo o actualizo VideoCloub? ¿Pierdo mis películas?
Nunca. VideoCloub trata tus carpetas de películas y series como patrimonio independiente. Actualizar o desinstalar el binario no toca jamás tus archivos multimedia.

### ¿Cómo puedo crear mi propio plugin para VideoCloub?
Consulta la **[Guía Técnica de Desarrollo de Plugins (`.vcp`)](desarrollo-plugins.md)**, donde encontrarás el contrato completo de backend Python, frontend JavaScript ESM, tokens de diseño y empaquetado.
