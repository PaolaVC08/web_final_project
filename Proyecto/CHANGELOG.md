# Changelog

Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/).

## [Sin publicar]

### Agregado
- Filtros del catálogo (nombre, marca, tipo y rango de precio) y paginación configurable (5, 10 o 20 por página).
- Clases `FiltroArticulos` y `Pagina`, y `Articulo.buscarPagina` / `buscarTipos`.
- `AccesoDatos.ejecutarConsulta(String, Object...)` con `PreparedStatement`.
- `db/03-demo-catalogo.sql`: 12 artículos de demostración (idempotente).
- Pruebas unitarias (JUnit 5) y de integración contra PostgreSQL (`*IT`, con `mvn verify`).
- `docs/verificacion-paridad.md` y `docker-compose.yml` para la base de datos.
- Informe de diagnóstico de la Fase 1 (`docs/`).

### Cambiado
- Proyecto Ant/NetBeans convertido a Maven (WAR) con `maven.compiler.release=17`.
- Plataforma: Tomcat 7 / JSF 2.1.1 → GlassFish 7.1.1 / Jakarta EE 10 (Faces 4.0, CDI 4.0, Servlet 6.0).
- Paquetes `javax.*` → `jakarta.*`; namespaces de Facelets y JSTL actualizados.
- `@ManagedBean` → `@Named` con ámbitos CDI; `LoginJB` inyecta `Identificado` en lugar de usar `HttpSession`.
- Descriptores reescritos: `web.xml` 6.0, `beans.xml` 4.0, `faces-config.xml` 4.0, `glassfish-web.xml`.
- Driver PostgreSQL 9.1-901 → 42.7.4.
- Scripts SQL convertidos a UTF-8.
- `ConsultaArticulos` pasa a `@ViewScoped`.

### Corregido
- Constructores de wrappers obsoletos (`new Float(...)`, etc.) y `finalize()` en `AccesoDatos`.
- Datos de ejemplo inconsistentes (cliente `opp` frente a usuario `opp026`, violaba la llave foránea).
- Búsquedas nuevas sin concatenar texto en el SQL (evita inyección en la funcionalidad agregada).

### Eliminado
- Archivos de NetBeans/Ant, `build/` y `dist/` versionados, `META-INF/context.xml`.
- Vistas sin uso: `consultarCatalogo_1.xhtml`, `consultarCatalogo_2.xhtml`, `templates/login.xhtml`.

### Pendiente / limitaciones conocidas (fuera del alcance de la tarea)
- Las consultas originales (login, altas, cambios) siguen concatenando SQL; contraseñas en texto plano.
- `FiltroAcceso` no está registrado en `web.xml` (igual que en el original).
