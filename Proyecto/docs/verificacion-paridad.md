# Verificación de paridad funcional (Fase 2)

Objetivo: comprobar que la aplicación migrada (Java 17, Jakarta EE 10, GlassFish 7.1.1)
se comporta igual que la original de 2012 (Tomcat 7 / JSF 2.1.1).

**Cómo se verificó:** despliegue en GlassFish 7.1.1 con la base `tiendasw` cargada con `db/01`, `db/02` y `db/03`,
recorriendo cada flujo en el navegador. Capturas en `docs/capturas/`.

Credenciales de prueba: administrador `admin` / `123456`; cliente `opp026` / `123456`.

| # | Flujo | Resultado esperado | Resultado obtenido | Captura |
|---|-------|--------------------|--------------------|---------|
| 1 | Abrir la página inicial | Carga `index` con el menú | _pendiente_ | |
| 2 | Login de administrador correcto | Entra y ve opciones de administrador | _pendiente_ | |
| 3 | Login de cliente correcto | Entra y ve opciones de cliente | _pendiente_ | |
| 4 | Login con contraseña incorrecta | Mensaje de error, no entra | _pendiente_ | |
| 5 | Consultar catálogo | Lista de artículos con imagen y detalles | _pendiente_ | |
| 6 | Agregar artículo (admin) | Se inserta y aparece en el catálogo | _pendiente_ | |
| 7 | Modificar artículo (admin) | Cambios visibles en el catálogo | _pendiente_ | |
| 8 | Eliminar artículo (admin) | Baja del artículo | _pendiente_ | |
| 9 | Cerrar sesión | Vuelve a estado no identificado | _pendiente_ | |

Diferencias conocidas y deliberadas respecto al original: ver `CHANGELOG.md` (sección "Cambiado" y "Corregido").
