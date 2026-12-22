<p align="center">
  <img src="../../Assets/README/cover.png" width="100%" alt="Orexin: un eclipse azul noche y arcos de color ámbar. Mantente despierto. Descansa a tiempo.">
</p>

# Orexin

[简体中文](README.zh-Hans.md) · [繁體中文](README.zh-Hant.md) · [English](../../README.md) · [日本語](README.ja.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · **Español**

[![Versión](https://img.shields.io/github/v/release/Orxooo/Orexin?color=56d7df&label=release)](https://github.com/Orxooo/Orexin/releases/latest)
![macOS 15+](https://img.shields.io/badge/macOS-15%2B-8ba6b8)
[![CI](https://github.com/Orxooo/Orexin/actions/workflows/compatibility.yml/badge.svg?branch=main)](https://github.com/Orxooo/Orexin/actions/workflows/compatibility.yml)
[![GPL-3.0-only](https://img.shields.io/badge/license-GPL--3.0--only-b7c8d6)](../../LICENSE)

**Mantén el Mac activo mientras trabajan Claude Code o Codex, incluso con la tapa cerrada.**

Orexin se instala en la barra de menús de macOS. El modo IA sigue la actividad de tus agentes. También puedes mantener el Mac activo hasta que termine una compilación o una descarga.

[Descargar la última versión](https://github.com/Orxooo/Orexin/releases/latest) · [Historial de cambios](../changelogs/es.md) · [Manual de uso](https://github.com/Orxooo/Orexin/wiki)

![Orexin 1.3.0 · Liquid Glass](../../Assets/README/orexin-1.3.0-en.png)

## 1.3.0 · Liquid Glass

Elige **Apariencia → Liquid Glass** para seguir el modo claro u oscuro del Mac. Orexin usa Liquid Glass nativo a partir de macOS 26 y materiales translúcidos en macOS 15.

El historial prepara las entradas en segundo plano y reutiliza las filas sin cambios. Las alertas se cargan al desplazarse. Las animaciones se detienen fuera de la vista o cuando la app está inactiva.

## Modo IA

1. En **Modos de trabajo**, elige **Modo IA**. Orexin muestra los agentes detectados e indica cuáles parecen estar trabajando. Si tienes una sesión de trabajo activa, finalízala primero.
2. Pulsa **Personalizar** en la tarjeta para añadir nombres de procesos o scripts sin rutas, como `my-agent, worker.py`. Estas herramientas y las ejecuciones puntuales reconocidas, como `codex exec` y `claude -p`, mantienen el Mac activo hasta que termina el proceso.
3. Elige **Modo despierto** para controlar la actividad manualmente o **Modo normal** para liberar las solicitudes de Orexin. Si cierras la interfaz, el servicio en segundo plano sigue supervisando los agentes.

**Agentes compatibles de serie** · Codex · Claude Code · Gemini CLI · Cursor Agent · Copilot CLI · OpenCode · Aider · Amp

Orexin comprueba los procesos aproximadamente cada cinco segundos. Estima la actividad en el propio Mac a partir de los argumentos de inicio, el uso de CPU, los subprocesos y las fechas de modificación de los archivos de sesión. Tras dos minutos sin actividad, un agente interactivo deja de impedir el reposo. Cuando vuelve a trabajar, Orexin vuelve a mantener el Mac activo. Una espera de red prolongada puede parecer inactividad. Para evitar interrupciones, elige el modo despierto.

El modo IA respeta la configuración de la tapa y del bloqueo. Si activas **Mantener desbloqueado al trabajar** y guardas tu contraseña, Orexin puede desactivar automáticamente la solicitud de contraseña al salir del reposo mientras detecte trabajo.

## Funciones

- **Control manual.** El modo despierto mantiene activo el Mac. Puedes configurar la pantalla, la tapa, el salvapantallas y el trabajo sin bloqueo. El modo normal libera la actividad mantenida por Orexin.
- **Control de pantalla:** Elige el brillo mínimo o normal, sigue el tiempo de apagado del sistema o apaga la pantalla al instante. Después de usar el brillo mínimo, una nueva sesión activa recupera el brillo normal.
- **Sesiones de trabajo:** finaliza una sesión tras una duración, a una hora concreta, cuando se cierre una aplicación o un proceso, o cuando termine una descarga.
- **Comandos y planes de ejecución:** ejecuta comandos en paralelo y consulta sus códigos de salida y registros. Define en JSON las dependencias, los límites de concurrencia y las ramas que se seguirán en caso de error.
- **Reglas automáticas y perfiles:** inicia el trabajo según la alimentación, las pantallas, los dispositivos, las aplicaciones, la red o la hora. Admite condiciones anidadas, simulaciones e importación y exportación de configuraciones.
- **Protección y avisos:** activa opcionalmente la protección por batería baja y temperatura elevada, y consulta los avisos de fallos del servicio, las advertencias de fin de sesión y los recordatorios de actualización. Admite notificaciones del sistema y ventanas emergentes dentro de la aplicación. Las actualizaciones se instalan manualmente.

Incluye los temas Liquid Glass, Tron, Zima Blue y Blade Runner 2049, y está disponible en chino simplificado, chino tradicional, inglés, japonés, francés, alemán y español. Consulta la [lista de funciones](../FEATURES.md) para obtener más información.

## Primeros pasos

Requiere un **Mac con Apple Silicon y macOS 15 o posterior**.

1. Descarga el paquete para Apple Silicon (cuyo nombre termina en `-arm64.zip`) desde la [página de versiones](https://github.com/Orxooo/Orexin/releases/latest), descomprímelo y mueve `Orexin.app` a Aplicaciones.
2. Elige un modo de trabajo. Para trabajar con la tapa cerrada, autoriza el servicio auxiliar en Preferencias y activa **Seguir funcionando con la tapa cerrada**.
3. Para recibir notificaciones del sistema, permítelas en **Mensajes y avisos** y envía un aviso de prueba.

El paquete está **firmado con Apple Development y aún no está notarizado con Developer ID**. Si macOS bloquea el primer inicio, comprueba el origen de la descarga y sigue las indicaciones de Privacidad y seguridad. No es necesario desactivar SIP ni desactivar Gatekeeper en todo el sistema.

Para verificar la descarga, coloca el archivo ZIP y el archivo `SHA256SUMS.txt` de la versión en el mismo directorio:

```sh
shasum -a 256 -c SHA256SUMS.txt
```

### Actualización

Espera a que terminen los comandos y los planes de ejecución, finaliza todas las solicitudes de mantener activo el Mac y detén el servicio de tareas en segundo plano:

```sh
/Applications/Orexin.app/Contents/Helpers/orexin service-stop
```

Después, sal de Orexin, sustituye la aplicación y vuelve a abrirla. Omite el paso `service-stop` si tu versión anterior no incluye ese comando. Se conservan las preferencias, el historial y los registros; las tareas anteriores no se vuelven a ejecutar.

### Consideraciones de uso

- «Mantener desbloqueado al trabajar» es opcional y requiere autenticar la cuenta. Desactiva la solicitud de contraseña al salir del reposo durante el trabajo y restablece la protección inmediata al terminar. En Preferencias → Núcleo y autorización, «Recordar la contraseña para autorizar automáticamente» está desactivado de forma predeterminada. Al activarlo, Orexin guarda la contraseña en el llavero local de macOS solo tras completar correctamente la autenticación y verificación, sin sincronizarla con iCloud. Al desactivarlo se elimina la contraseña guardada. Sin una contraseña guardada, se solicita en cada nuevo trabajo; si se rechaza la contraseña guardada, se elimina y se permite un intento manual. Orexin no desbloquea un Mac que ya esté bloqueado.
- Un brillo del 0 % no equivale al reposo de la pantalla. Apagarla puede afectar a las capturas de pantalla o a la automatización de la interfaz que dependan de ella.
- Volver al modo normal solo libera las solicitudes de Orexin para mantener activo el Mac. Otras aplicaciones pueden seguir impidiendo el reposo.
- La protección térmica utiliza los niveles de presión térmica de macOS, no lecturas en grados Celsius. Cuando baja la temperatura, el trabajo detenido no se reinicia automáticamente.
- Si el servicio auxiliar se desconecta y el trabajo termina, cambia al modo normal y reinicia el núcleo en Preferencias → Núcleo y autorización antes de volver a empezar.
- Después de cambiar los avisos de sesiones o reglas, o de permitir las notificaciones del sistema por primera vez, reinicia el núcleo para aplicar los ajustes.

## Gestión de tareas y CLI

El núcleo en segundo plano gestiona los modos de trabajo manuales, las sesiones programadas, las reglas automáticas, los comandos y los planes de ejecución. Continúan tras cerrar la interfaz. Los atajos de teclado y la distribución de AppleScript siguen siendo puntos de entrada de la interfaz y requieren su proceso. Tras reiniciar el núcleo no se vuelve a ejecutar el trabajo anterior; las tareas incompletas se marcan como desconectadas.

La CLI está incluida en el paquete de la aplicación y no necesita una instalación adicional:

```sh
orexin=/Applications/Orexin.app/Contents/Helpers/orexin
"$orexin" service-start
"$orexin" run --title Build -- make
"$orexin" list --json
```

De forma predeterminada, al terminar un comando se libera la solicitud de esa tarea para mantener activo el Mac. Añade `--after sleep` para iniciar una cuenta atrás de 60 segundos antes del reposo si el comando termina correctamente. Todas las solicitudes que se solapen deben finalizar correctamente, y ninguna otra sesión o regla debe seguir necesitando mantener activo el Mac. Liberar una solicitud no termina su comando.

La opción «Mantener desbloqueado al trabajar» debe autorizarse primero en la interfaz; la CLI no muestra diálogos de contraseña. Consulta la [guía de la CLI](../CLI.md) y la [guía de planes de ejecución](../EXECUTION-PLANS.md) para conocer las opciones, la integración de tareas externas y el formato de los planes.

## Compilar desde el código fuente

Requiere **Xcode 26+ y Swift 6**.

```sh
git clone https://github.com/Orxooo/Orexin.git
cd Orexin
swift test --arch arm64 --scratch-path /tmp/orexin-test-build
./scripts/build-app.sh
```

Las compilaciones locales usan el canal Dev de forma predeterminada. Para una versión estable, establece `OREXIN_BUILD_CHANNEL=stable` e indica la versión pública con `OREXIN_VERSION`.

La aplicación se genera en `/tmp/orexin-dist/Orexin.app` y utiliza una firma ad hoc de forma predeterminada. El funcionamiento con la tapa cerrada exige que la aplicación y el servicio auxiliar estén firmados con el mismo certificado de desarrollador de Apple:

```sh
OREXIN_SIGN_IDENTITY='Nombre del certificado o SHA-1' ./scripts/build-app.sh
```

Usa `OREXIN_BUILD_DIR` y `OREXIN_OUTPUT_DIR` para definir los directorios de compilación y de salida. La CI está configurada con Xcode 26.3 en macOS 15 / 26; consulta los resultados en [Actions](https://github.com/Orxooo/Orexin/actions/workflows/compatibility.yml).

## Documentación y comentarios

- [Perfiles de trabajo](../WORK-CONFIGURATION.md) · [Diccionario de AppleScript](../../Resources/Orexin.sdef) · [Seguridad](../../SECURITY.md)
- [Informar de un problema](https://github.com/Orxooo/Orexin/issues/new/choose) · [Debates](https://github.com/Orxooo/Orexin/discussions) · [Informes privados de vulnerabilidades](https://github.com/Orxooo/Orexin/security/advisories/new)
- [Guía de contribución](../../.github/CONTRIBUTING.md) · [Código de conducta](../../.github/CODE_OF_CONDUCT.md)

El historial y los registros locales se guardan en `~/Library/Application Support/Orexin/`. Los datos antiguos de WakeMac no se migran ni se eliminan automáticamente. Revisa los registros para detectar información privada antes de compartirlos.

## Licencia

[GPL-3.0-only](../../LICENSE) · © 2026 Orxooo. Las licencias de recursos de terceros se detallan en [NOTICE](../../NOTICE).
