# AUREN

Aplicación Flutter de hábitos y crecimiento personal. **Se abre directamente, sin iniciar sesión ni configurar un backend.** Los hábitos, el progreso, el mundo y las preferencias se guardan localmente en el dispositivo.

## Ejecutar

Requisitos: Flutter estable 3.24.5 o posterior. Para compilar, Android necesita JDK 17 y Android SDK 34; iOS necesita macOS, Xcode y CocoaPods.

```sh
flutter pub get
flutter analyze
flutter run
flutter test
```

No hacen falta archivos `.env`, claves, proyecto Supabase, credenciales OAuth ni conexión a Internet para usar las funciones principales.

## Datos y privacidad

- Android e iOS guardan el estado en un archivo privado dentro del contenedor de la aplicación.
- No se crea cuenta ni se envían hábitos a un servidor. Los datos no se sincronizan entre dispositivos.
- Desde **Perfil** puedes borrar los datos locales. Si desinstalas la aplicación, el acceso a esos datos puede perderse.
- Las notificaciones son locales y opcionales. El permiso solo se solicita cuando eliges probar una notificación.

Los archivos de `supabase/` se conservan como material opcional para una futura versión con sincronización; la aplicación actual no los utiliza.

## Alcance

Incluye hábitos diarios y semanales, edición y pausado, registro diario sin recompensas duplicadas, XP, niveles, crecimiento de cinco árboles, mascota amable, tutorial de LUMI, perfil local, estadísticas recientes y prueba de notificación local.

No incluye sincronización entre dispositivos, autenticación, recordatorios horarios recurrentes, notificaciones push, misiones dinámicas, tienda/inventario ni suite de integración/navegación.

## Validación

`flutter analyze`, `flutter test` y la compilación del APK Android pasan en GitHub Actions. El APK de esta entrega está firmado con la clave de desarrollo; antes de publicarlo en una tienda, configura una clave de release propia. La compilación iOS debe ejecutarse en macOS con Xcode y CocoaPods.
