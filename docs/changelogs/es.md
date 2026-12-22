# Historial de cambios

[简体中文](zh-Hans.md) · [繁體中文](zh-Hant.md) · [English](../../CHANGELOG.md) · [日本語](ja.md) · [Français](fr.md) · [Deutsch](de.md) · **Español**

[Volver al README](../i18n/README.es.md)

Los paquetes de instalación y las instrucciones de actualización están en la [página de versiones](https://github.com/Orxooo/Orexin/releases).

## 1.3.0 · Liquid Glass — 2026-12-22

### Novedades

- Elige **Apariencia → Liquid Glass** para seguir el modo claro u oscuro del Mac. Orexin usa Liquid Glass nativo a partir de macOS 26 y materiales translúcidos en macOS 15.
- La ventana principal y los dos paneles de la barra de menús incorporan nuevos controles e iconos Lucide. La barra lateral flota sobre el fondo. Los textos en inglés se adaptan mejor a ventanas estrechas.

### Mejoras

- El historial prepara las entradas en segundo plano y reutiliza las filas sin cambios. Las alertas se cargan al desplazarse. Las animaciones se detienen fuera de la vista o cuando la app está inactiva.
- El modo IA y las reglas comparten la detección de procesos. Orexin evita lecturas repetidas de energía y pantalla, actualiza la barra de menús cuando hay cambios y guarda solo los planes modificados. El CLI recibe un aviso al terminar cada comando. Al salir normalmente se completan las escrituras pendientes del historial.
- La versión estable sigue buscando actualizaciones. Las versiones Dev omiten la búsqueda sin cambiar las preferencias de la versión estable.

### Correcciones

- Si llegan varias alertas a la vez, solo aparece un cuadro de diálogo. «Marcar todo como leído» conserva el historial.

## 1.2.0 · AI Mode — 2026-12-15

- En Modos de trabajo, selecciona **Modo IA** para ver qué agentes están abiertos y cuáles parecen estar trabajando. Orexin mantiene activo el Mac mientras trabajan Claude Code, Codex y otros agentes. Tras unos dos minutos sin actividad interactiva, el modo IA permite el reposo hasta que se reanude el trabajo. Otras tareas pueden seguir impidiendo el reposo.
- Los comandos por lotes detectados, como `claude -p` y `codex exec`, mantienen activo el Mac hasta que terminan. Puedes añadir nombres de procesos o scripts para obtener el mismo comportamiento.
- Una vez registrado y autorizado el núcleo en segundo plano, macOS puede reiniciarlo tras un fallo. Los ajustes explican los permisos de ubicación y Bluetooth independientes del núcleo.
- Las reglas responden a eventos del sistema. Orexin evita reenviar datos sin cambios, reduce los eventos de energía duplicados y elimina los registros antiguos de tareas que ya no figuran en el historial.

## 1.1.2 — 2026-12-03

- Menor uso de CPU y memoria mientras Orexin permanece en la barra de menús: las ventanas ocultas ya no se actualizan y la sincronización omite el historial y los avisos sin cambios.
- Las órdenes y la interfaz de control local ya no sondean ni ocupan hilos mientras esperan resultados.
- El socket de control local se ha trasladado a `~/Library/Application Support/Orexin/Control/`, donde otras cuentas no pueden ocuparlo antes. Tras actualizar directamente desde la 1.1.1, Orexin sigue usando un núcleo 1.1.1 que aún esté en ejecución.
- Se ha corregido un problema por el que el latido y un cambio de modo podían modificar a la vez la conexión con el servicio auxiliar de tapa cerrada.
- El código fuente usa ahora el modo de lenguaje Swift 6 y todos los módulos llevan el nombre Orexin.

## 1.1.1 — 2026-11-16

- El núcleo en segundo plano gestiona los modos, sesiones, reglas automáticas, órdenes y planes de ejecución después de cerrar la interfaz.
- Se ha corregido un problema que podía impedir volver a abrir la interfaz mientras el núcleo estaba activo.
- Durante el trabajo con la tapa cerrada, el núcleo comprueba la prevención del reposo y la vuelve a activar si se desactiva. Si ya estaba activada antes del trabajo y Orexin no la modificó, se conserva.
- Se ha añadido la autorización automática opcional mediante el Llavero, desactivada por defecto. La contraseña solo se guarda tras autenticar y verificar correctamente.
- Se ha corregido el estado mostrado al solicitar el reposo inmediato. Si el núcleo está ocupado, rechaza la solicitud y mantiene el trabajo en curso.

## 1.1.0 — 2026-11-04

### Novedades

- Hay dos paneles para la barra de menús: cabina y barra horizontal. Puedes cambiarlos en Apariencia y recorrer los accesos directos con las flechas.
- Los temas Tron, Zima Blue y Blade Runner 2049 tienen imágenes nuevas que cambian aleatoriamente, cada una con su propia animación.

### Mejoras

- Los modos de trabajo pasan a ser «Modo despierto» y «Modo normal». Puedes configurar la pantalla, la tapa, el salvapantallas y el trabajo sin bloqueo. «Sesión de trabajo» pasa a llamarse «Configuración de vigilia».
- Se han reorganizado las páginas de modos, configuración, activadores, cierre automático y preferencias, con botones, interruptores y estados coherentes.

### Correcciones

- Al iniciar una nueva sesión activa después de usar la luminosidad mínima, se recupera la luminosidad normal.
- Al recuperar la pantalla desde el brillo mínimo, la solicitud de trabajo pasa a brillo normal para que el ajuste anterior no vuelva a oscurecerla.
- Se corrigen los botones de permisos de Wi-Fi y Bluetooth cuando el acceso ya está concedido o denegado.

## 1.0.5 · Hotfix 4 — 2026-11-02

### Correcciones

- Corregida la restauración por teclado cuando macOS omite el indicador de bloqueo de una sesión de consola activa con sesión iniciada.
- La interfaz detecta Esc y las teclas de brillo y envía la solicitud de restauración al servicio en segundo plano. Corregidas la comprobación de permisos de monitorización de entrada y la sincronización de avisos; el trabajo continúa tras restaurar el brillo.

## 1.0.5 · Hotfix 3 — 2026-10-31

### Novedades

- Añadida la restauración con Esc o teclas de brillo, activada de forma predeterminada: en modo escritorio con brillo mínimo, se restaura el brillo anterior sin finalizar el trabajo. Seleccionar el brillo mínimo de nuevo para volver a atenuar.

### Mejoras

- Sincronización del estado y los avisos de permiso de monitorización de entrada entre el servicio y la interfaz, conservando la restauración al despertar.

## 1.0.5 · Hotfix 2 — 2026-10-28

### Mejoras

- Mantener el escritorio, la pantalla y evitar el salvapantallas no requiere contraseña. El trabajo temporal sin bloqueo reutiliza una autorización válida y la comprueba por separado tras cambiar el proceso.
- Los errores de autorización e inicio usan el idioma elegido, incluidos los avisos antiguos en inglés conservados, sin cambiar el historial guardado.

### Correcciones

- La interfaz reinicia automáticamente el servicio desconectado, se reconecta con espera progresiva y restaura sus solicitudes de trabajo aún válidas usando la aprobación existente. No se repiten comandos ni planes y se respetan las paradas explícitas.
- Una interrupción temporal del servicio con la tapa cerrada permite recuperar su permiso de energía existente. Los rechazos de políticas y las autorizaciones caducadas siguen siendo errores; el inicio en frío restaura la protección por contraseña.

## 1.0.5 · Hotfix 1 — 2026-10-28

### Mejoras

- Aclarados los mensajes del modo de escritorio y de autorización. Añadida la etiqueta HotFix 1 y su ordenación como actualización estable.

### Correcciones

- Corregidos los avisos que indicaban por error que el servicio auxiliar no estaba autorizado. Ahora se comprueba la conexión firmada real y los fallos de conexión se pueden recuperar al reintentar.
- El bloqueo por inactividad se pausa mientras se impide el reposo de la pantalla. Mantener el escritorio visible y evitar el salvapantallas tienen prioridad, sin cambiar las reglas guardadas.

## 1.0.5 — 2026-10-27

### Mejoras

- Cerrar de nuevo la tapa o seleccionar explícitamente el brillo mínimo reactiva la atenuación. Se conservan los ajustes de pantalla, también cuando el servicio independiente gestiona las tareas.

### Correcciones

- Corregido el retorno del brillo a cero tras abrir la tapa, despertar la pantalla o desbloquear durante el trabajo en segundo plano. Se restaura el brillo anterior y las tareas continúan.

## 1.0.4 — 2026-10-26

### Mejoras

- La autorización de accesibilidad muestra su estado y abre Ajustes del Sistema. El movimiento del puntero explica por qué está esperando o en pausa.
- Editor de reglas reorganizado con campos etiquetados, opciones avanzadas plegables, acciones Guardar y Cancelar fijas y menos bordes y zonas de desplazamiento anidados.

### Correcciones

- Corregidos los interruptores de sesión anulados por la política de pantalla. La prevención del salvapantallas se puede desactivar por separado; al activarla se elige una política compatible.

## 1.0.3 — 2026-10-25

### Novedades

- Se añade «Mensajes y avisos», que guarda los mensajes de actualización, fallos del servicio, vencimiento de solicitudes, advertencias de fin de sesión y protección térmica.
- Se admiten ventanas emergentes y notificaciones de macOS para los eventos importantes, sin repetir avisos ni mostrar alertas pendientes cuya causa ya se haya resuelto.

### Mejoras

- Se buscan actualizaciones después del inicio y cada 6 horas. Solo se avisa una vez por versión; la descarga y la instalación son manuales.
- Se actualizan las instrucciones de uso y las capturas de pantalla en chino e inglés.

## 1.0.2 — 2026-10-22

### Correcciones

- Se corrige el problema que impedía cerrar la ventana principal y el panel de acceso rápido, así como usar el menú «Cerrar» y `⌘W`. La barra de menús y las tareas en segundo plano siguen funcionando al cerrar las ventanas.

## 1.0.1 — 2026-10-18

### Correcciones

- Se corrigen el parpadeo cada segundo del panel de la barra de menús durante el trabajo, los textos superpuestos y los saltos de diseño.

## 1.0.0 · Initial Release — 2026-10-18

Primera versión estable.

### Novedades

- Se añade un servicio de tareas independiente en segundo plano para que los comandos y los planes de ejecución continúen después de cerrar la interfaz.
- Se añaden planes de ejecución JSON con dependencias, ejecución secuencial y en paralelo, límites de concurrencia, ramas en caso de error y registros por elemento.
- Se pueden cancelar los comandos de un plan que aún no hayan empezado. Los comandos ya iniciados siguen ejecutándose, y el reinicio del servicio no vuelve a ejecutar las tareas.

### Mejoras

- Se unifican los botones, selectores e interruptores; se corrige el diseño de tarjetas, filtros y registros; y se mejora el uso en ventanas estrechas y con el teclado.

### Correcciones

- Se corrige el problema que impedía a la CLI incluida en el paquete de instalación iniciar el servicio en segundo plano.

## 0.3.0 Preview 1 — 2026-10-18

El nombre del ZIP original contiene `0.3.1`. La aplicación incluida es la versión `0.3.0 Preview.1` (compilación 38).

### Novedades

- Se añaden reglas avanzadas con condiciones anidadas, prioridades, cumplimiento sostenido de condiciones, intervalos entre activaciones y simulaciones.
- Se añade el análisis de energía para consultar las aserciones de energía del sistema, los procesos de origen identificables y la cronología de eventos.
- Se añaden perfiles de trabajo e importación y exportación en JSON, con vista previa de diferencias y opciones de combinar o sustituir. Las reglas y los scripts importados deben activarse en el equipo local.
- La CLI admite perfiles de trabajo, simulaciones de reglas, consultas de energía e importación y exportación de configuraciones.

### Mejoras

- Se corrigen la alineación y el diseño en ventanas estrechas de la página de gestión de tareas, además de los errores de compilación con Xcode 26.3.

## 0.2.0 Preview — 2026-10-14

### Novedades

- Se añade la gestión de tareas en paralelo, con códigos de salida, registros y estados de mantenimiento de actividad independientes para cada tarea.
- Se añade la CLI integrada `orexin`, que permite ejecutar comandos, registrar tareas externas, enviar señales de actividad y consultar estados.
- La finalización de una tarea no afecta a las demás. Cuando todas terminan correctamente y ninguna otra fuente mantiene activo el Mac, puede comenzar una cuenta atrás de 60 segundos antes del reposo.
- Se puede liberar el mantenimiento de actividad por tarea o para todas las tareas, sin terminar los comandos en ejecución.

### Mejoras

- Se ajusta el diseño de la página de tareas y se completan los textos en los siete idiomas.

## 0.1.0 Preview — 2026-10-12

Primera versión preliminar pública.

### Novedades

- Modos de trabajo en segundo plano y en el escritorio, sesiones programadas o condicionales, control del brillo y apagado de pantalla.
- Activación automática, tareas de comandos, protección térmica y por batería baja, e historial local de ejecución.
- Panel en la barra de menús, tres temas, siete idiomas y sonidos de clic opcionales.
- Búsqueda de actualizaciones de versiones preliminares.
- Publicación con la licencia GPL-3.0-only.

### Correcciones

- Se corrigen las solicitudes repetidas de reposo al finalizar una sesión programada y el desplazamiento horizontal al cambiar entre algunas páginas.
