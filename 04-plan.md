# 5. Plan de migración priorizado

## 5.1 Pasos ordenados por prioridad

Esfuerzo estimado para una persona trabajando a mano (incluye revisión y verificación). Prioridad 1 es lo que bloquea todo lo demás.

| Prior. | Paso | Archivos afectados | Esfuerzo | Riesgo | Depende de |
|---|------------------------------|-------------------|-----|-----|------|
| 1 | Preparar entorno: JDK 17, GlassFish 7.1.1, PostgreSQL, importar el proyecto original al repositorio | Repositorio, entorno | 0.5 h | Bajo | n/a |
| 2 | Build: pasar de Ant a Maven (WAR, `release 17`), quitar `jsf-*.jar`, JSTL y driver viejo, `.gitignore` | `pom.xml`, estructura de carpetas | 1.0 h | Bajo | 1 |
| 3 | Limpiar APIs obsoletas de Java (constructores de envoltorios, `finalize`, `newInstance`, genéricos) | `AccesoDatos`, `Usuario`, `Articulo`, `Cliente` | 0.5 h | Bajo | 2 |
| 4 | Scripts de BD a UTF-8 y contenedor/instancia de PostgreSQL reproducible | `creacion.sql`, `llenado.sql` | 0.5 h | Medio (acentos) | 1 |
| 5 | Descriptores: `web.xml` 6.0, `faces-config.xml` 4.0, `beans.xml`, `glassfish-web.xml` | `WEB-INF/*` | 0.5 h | Medio | 2 |
| 6 | `javax.*` a `jakarta.*` en las 8 clases Java (con revisión manual) | validadores, filtro, beans | 0.5 h | Bajo | 5 |
| 7 | Plantillas y páginas: namespaces, JSTL, `${}` a `#{}`; eliminar los 3 archivos sobrantes | 13 XHTML | 1.0 h | Medio | 5 |
| 8 | **Managed beans a CDI**: `@Named` y ámbitos, `@Inject` de `Identificado` en `LoginJB`, clases serializables | 4 beans, `Usuario`, `Cliente`, `Articulo`, `FiltroAcceso` | 1.0 h | **Alto** | 6 |
| 9 | Pruebas unitarias (validadores, roles, `LoginJB`) e integración (capa de datos contra PostgreSQL) | `src/test` | 2.0 h | Medio | 8 |
| 10 | Despliegue en GlassFish y verificación de paridad por pantalla y flujo | WAR, documento de verificación | 1.0 h | Medio | 8 |
| | **Total Fase 2** | | **8.5 h** | | |

Los pasos 6 a 8 deben hacerse seguidos: entre el 6 y el 8 el proyecto no compila contra Jakarta EE 10.

## 5.2 Agrupación en commits (4 por fase)

| Fase | Commit | Contenido | Pasos |
|---|---|-------------------------|---|
| 1 | 1 | Inventario de dependencias y APIs obsoletas | n/a |
| 1 | 2 | Paquetes `javax.*` a migrar | n/a |
| 1 | 3 | Beans, descriptores y plantillas que cambian | n/a |
| 1 | 4 | Plan de migración y PDF final | n/a |
| 2 | 1 | Maven y Java 17 (todavía con `javax`, compilando), limpieza de APIs, scripts de BD | 2, 3, 4 |
| 2 | 2 | Migración a Jakarta EE 10: descriptores, Java y XHTML | 5, 6, 7 |
| 2 | 3 | Managed beans a CDI | 8 |
| 2 | 4 | Pruebas y verificación de paridad | 9, 10 |
| 3 | 1 a 4 | Filtrado y paginación del catálogo: datos parametrizados, lógica de página, interfaz, pruebas (estimado 2.5 h) | n/a |
| 4 | 1 a 4 | README, changelog, presentación y etiqueta final (estimado 2 h) | n/a |

## 5.3 Verificación de paridad (criterio de aceptación)

La Fase 2 termina cuando cada flujo se comporta igual que en el original. Se compara contra una captura del original (WAR de `dist/`) o, si no arranca, contra la descripción del flujo y los diagramas de 2012.

| # | Flujo | Resultado esperado |
|---|-------------------------|-------------------------------|
| 1 | Entrar al sitio sin identificarse | Página de inicio. El menú muestra "Login" |
| 2 | Consultar el catálogo sin identificarse | Lista de artículos con baja lógica = 0. Sin botones de edición |
| 3 | Login de administrador (`admin` / `123456`) | Menú con "Logout" y "Bienvenido admin". El catálogo muestra Agregar, Modificar y Eliminar |
| 4 | Login de cliente (`opp026` / `123456`, tras corregir los datos de prueba, ver 5.4) | El catálogo muestra el botón "Enviar" y no los de administrador |
| 5 | Login con datos incorrectos | Se queda en la misma vista, sin mensaje (comportamiento original) |
| 6 | Alta de artículo (administrador) | El artículo aparece en el catálogo |
| 7 | Modificación de artículo | Los cambios se ven en el catálogo |
| 8 | Baja lógica | El artículo deja de verse, la fila sigue en BD con `bajalogica=1` |
| 9 | Logout | Sesión invalidada, regreso al inicio |

## 5.4 Hallazgos fuera del alcance (se documentan, no se corrigen en la Fase 2)

La actividad exige migrar "sin cambios de comportamiento". Estos puntos se registran para decidir después:

| Hallazgo | Dónde | Impacto |
|-------------------|----------------|-------------------------------|
| SQL armado por concatenación de cadenas | `Usuario`, `Cliente`, `Articulo` | Inyección SQL. Se corrige en la Fase 3 (consultas parametrizadas), porque el filtrado la necesita |
| Contraseñas en texto plano | tabla `usuario` | Almacenamiento inseguro. Corregible con Jakarta Security si se elige esa opción |
| Credenciales de BD fijas en el código | `AccesoDatos` | No configurable por entorno |
| `FiltroAcceso` sin registrar | `web.xml` | El control de acceso lo hace solo la vista (`rendered`). Abrir directamente `articuloEdicion` no pasa por el filtro |
| `Cliente.insertar` escribe `tipo=1` como valor en el `INSERT` | `Cliente` | Probablemente SQL inválido (`values (…, tipo=1)`; no se ejecutó). Sin uso en las pantallas actuales |
| **Datos de prueba inconsistentes**: `llenado.sql` inserta el cliente `opp`, pero el usuario de tipo cliente se llama `opp026`. `cliente.clave` es llave foránea de `usuario.clave`, así que ese `INSERT` viola la restricción, y `opp026` queda sin fila en `cliente` | `llenado.sql` | Con los datos originales el login de cliente no puede funcionar (la consulta hace `cliente natural join usuario`). Se corrige en los scripts de la Fase 2 (cliente `opp026`) para poder verificar el flujo 4 |
| Patrones de fecha `YYYY` y `yyy` | `articuloEdicion`, `consultarCatalogo` | Fechas incorrectas en casos de fin de año |
| `registrarCliente.xhtml` a medias | `web/` | Formulario sin bean ni enlace |
| Salidas `failure` y `error` sin navegación | `LoginJB`, `EdicionArticulo` | El usuario no recibe retroalimentación |

## 5.5 Riesgos y mitigaciones

| Riesgo | Mitigación |
|------------------------|-------------------------------------------|
| El login deja de funcionar al pasar a CDI | Paso 8 explícito. Prueba unitaria de `LoginJB` con `Identificado` inyectado y prueba de flujo 3 y 4 |
| Falla el despliegue por beans de sesión no serializables | Clases `Serializable` y `Connection` fuera del estado de sesión |
| GlassFish 7 y la versión de Java | Se usa GlassFish 7.1.1 sobre JDK 17. GlassFish 8 exige JDK 21 como mínimo |
| Caracteres rotos tras mover scripts a UTF-8 | Comparar el conteo de artículos y los textos con acentos tras cargar la BD |
| Estilos perdidos por `class` en componentes Faces | Revisión visual de cada pantalla en la verificación de paridad |
| Cambios automáticos sin revisar | Cada commit incluye en el cuerpo qué se cambió y por qué |
