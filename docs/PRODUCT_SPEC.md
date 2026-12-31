# AUREN — concepto y diseño funcional

## Visión
AUREN convierte el cultivo de hábitos saludables en una experiencia de crecimiento personal. El usuario cuida una mascota, hace crecer árboles y explora un mundo natural. LUMI, una pequeña hada luminosa, enseña y acompaña sin presionar.

## Pilares
1. Hábitos reales primero: crear, programar, completar, pausar y revisar hábitos.
2. Mundo vivo: progreso representado mediante árboles y mascota.
3. Acompañamiento: tutorial de LUMI, retomable y no intrusivo.
4. Motivación respetuosa: sin castigos por descansar o fallar.
5. Privacidad y control: datos guardados localmente, sin cuenta ni sincronización obligatoria.

## Estado de implementación

La aplicación actual está en `../lib` y funciona localmente, sin registro, inicio de sesión, credenciales ni conexión a un backend. El estado se guarda en el almacenamiento privado nativo del dispositivo mediante `../lib/services/local_state_store.dart`. Los datos no se sincronizan.

La aplicación implementa CRUD de hábitos, selección de frecuencia y días semanales, pausado, check-in con una recompensa al día, experiencia/niveles, árboles por categoría, interacciones positivas de mascota, tutorial persistente de LUMI, perfil local y resumen estadístico. Las ausencias no restan progreso.

El esquema PostgreSQL opcional que se conserva en `../supabase/migrations/` define `profiles`, `habits`, `habit_schedules`, `habit_completions`, `pets`, `pet_interactions`, `trees`, `world_items`, `user_inventory`, `achievements`, `user_achievements`, `missions`, `notifications` y `user_preferences`, con índices, claves foráneas, restricciones y RLS. No lo consume esta versión de la app.

## Trabajo pendiente

- La notificación local es una prueba manual. No hay programación recurrente ni FCM, por lo que la aplicación no afirma enviar recordatorios o push.
- No hay sincronización entre dispositivos ni copia de seguridad en la nube.
- Añadir objetivos semanales acumulativos, historial/calendario detallado, misiones dinámicas, tienda/inventario, insignias presentadas, personalización de mascota, animación avanzada y pruebas de integración/navegación.
- Revisar accesibilidad y tamaños de pantalla; validar RLS con dos usuarios diferentes antes de desplegar.
