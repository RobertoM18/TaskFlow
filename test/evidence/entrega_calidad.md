# Evidencia de documentación y calidad

Fecha de revisión: 10 de diciembre de 2026 (America/Guayaquil).
Entorno: Windows, Flutter 3.47.8 estable y Dart 3.13.7.

## Comprobaciones repetibles

| Comando | Resultado | Salida |
| --- | --- | --- |
| `flutter pub get` | Dependencias resueltas; avisos de versiones más nuevas, sin actualizar restricciones. | La resolución también se registra al ejecutar el análisis. |
| `dart format lib test` | 37 archivos revisados, 0 modificados. | [Formato](entrega_formato.txt) |
| `flutter analyze` | Sin incidencias. | [Análisis](entrega_analisis.txt) |
| `flutter test --reporter expanded` | 39 pruebas aprobadas. | [Pruebas](entrega_pruebas.txt) |
| `flutter test --no-pub tool/api_smoke_test.dart` | Consulta real HTTP 200, prueba aprobada. | [Salida API](entrega_api.txt), [respuesta resumida](api_http.txt) |

## Lista de verificación

- [x] La consulta real de la API responde mediante `TaskApiService` y Dio; no se realizaron escrituras remotas en esta comprobación.
- [x] Arranque real en web, apertura del detalle de la tarea 23 del usuario 2 y regreso al listado, verificados visualmente en el navegador integrado.
- [x] Lista, detalle y navegación por id: cubiertos por `test/widget_test.dart` y `test/api_widget_test.dart`.
- [x] Formulario y CRUD exitoso o fallido: cubiertos por `test/crud_test.dart`, `test/api_widget_test.dart` y `test/task_widgets_test.dart`.
- [x] Error y Reintentar: cubiertos por `test/task_failure_test.dart`, `test/task_widgets_test.dart` y `test/api_widget_test.dart`.
- [x] Búsqueda, pendientes, combinación y limpieza sin pérdida de datos: `test/task_search_test.dart`.
- [x] Validación y recuperación de preferencias con almacenamiento simulado: `test/user_preferences_test.dart`.
- [x] README con instalación, rutas reales, arquitectura, campos JSON, capturas y límites de persistencia.
- [ ] Revisión por otra persona utilizando únicamente el README.
- [ ] Instalación y recorrido manual en emulador o teléfono Android; no había Android conectado en `flutter devices`.
- [ ] Compilación y prueba de APK; esta entrega no aporta un APK validado.

Las pruebas habituales usan datos controlados y no acreditan persistencia remota. La prueba HTTP adicional consulta JSONPlaceholder realmente. Las capturas de widgets enlazadas en el README son evidencia visual automatizada; las capturas web de preferencias son de la sesión 13, no nuevas.

## Ejecución web de esta entrega

Se ejecutó `flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8787` y se abrió `http://127.0.0.1:8787` en el navegador integrado. Flutter compiló y sirvió la aplicación. Se observó la lista remota, se seleccionó «et itaque necessitatibus maxime molestiae qui quas velit» y el detalle mostró identificador 23, usuario 2 y estado pendiente. Volver al listado recuperó la lista. No se modificaron tareas ni preferencias durante este recorrido. Esta comprobación fue realizada por el agente; no sustituye la revisión por un compañero ni la prueba en Android.

## Registro de revisión por pares pendiente

| Entorno del revisor | Paso que requirió ayuda | Error o duda | Corrección y nueva comprobación |
| --- | --- | --- | --- |
| Pendiente | Pendiente | Pendiente | Pendiente |

No se presenta como realizada una revisión humana independiente. No se incluyen credenciales ni configuración privada. El directorio preexistente `evidencias/` queda fuera de este avance.
