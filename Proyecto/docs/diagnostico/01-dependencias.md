# 1. Alcance y metodología

**Proyecto analizado:** `proyectoUII` ("SOFT W-LEARN"), tienda de software desarrollada en 2012 para la materia Lenguajes Web (Proyecto 2, Instituto Tecnológico de Orizaba). Usa JavaServer Faces con Facelets, acceso a datos por JDBC y PostgreSQL. Cubre tres casos de uso: login, alta/modificación/baja lógica de artículos (solo administrador) y consulta pública del catálogo.

**Tamaño del código:** 14 clases Java (1,075 líneas), 7 páginas y 9 plantillas XHTML, 2 scripts SQL (170 líneas), 6 archivos JavaScript y recursos estáticos (CSS e imágenes).

**Destino de la migración:** JDK 17, GlassFish 7.1.1 (Jakarta EE 10: Faces 4.0, CDI 4.0, Servlet 6.0) y PostgreSQL.

**Método.** Diagnóstico estático, sin modificar código:

- Revisión manual de todos los archivos fuente, descriptores y plantillas.
- `jdeprscan --release 17` sobre las clases compiladas originales (APIs obsoletas).
- `jdeps` sobre las mismas clases (dependencias hacia `javax.*`).
- `grep` sobre `src/` y `web/` (paquetes, namespaces, expresiones EL).
- Lectura de los `MANIFEST.MF` de cada `.jar` incluido en `WEB-INF/lib` para fijar versiones exactas.

**Limitación.** No se ejecutó la aplicación original durante el diagnóstico. La línea base de comportamiento se documenta en la Fase 2 (ver sección 5.3).

# 2. Dependencias y versiones incompatibles o descontinuadas

| Componente | Versión encontrada | Evidencia | Problema | Reemplazo propuesto |
|---------------|--------------|--------------|------------------------------|------------------------|
| Nivel del compilador | Java 1.6; bytecode versión 50, compilado con JDK 1.7.0 y Ant 1.8.3 | `javac.source/target=1.6`, `platform.active=JDK_1.6`, `file Articulo.class` | Código y binarios de la era Java 6. No hay generics modernos, `var`, `try-with-resources` ni `release` explícito | Maven con `maven.compiler.release=17` |
| Mojarra (`jsf-api.jar`, `jsf-impl.jar`) | 2.1.1-FCS (JSF 2.1, Java EE 6) | `MANIFEST.MF` de ambos jar | Descontinuada, usa `javax.faces`. Empaquetada en el WAR chocaría con la implementación que ya trae GlassFish 7 | Quitar del WAR. Usar Jakarta Faces 4.0 provisto por el servidor |
| JSTL (`jstl.jar`, `standard.jar`) | 1.1.2 | `MANIFEST.MF` | Biblioteca de la era JSP 2.0, URI `java.sun.com/jsp/jstl/core`, paquete `javax.servlet.jsp.jstl` | Jakarta Tags 3.0 (`jakarta.tags.core`), provisto por el servidor |
| Driver JDBC (`postgresql-9.1-901.jdbc4.jar`) | 9.1-901, JDBC 4 | Nombre del archivo | Driver de 2012 para PostgreSQL 9.1 y Java 6/7. Sin soporte ni correcciones de seguridad | `org.postgresql:postgresql` 42.7.x (confirmar la última 42.x al compilar) |
| Bibliotecas de NetBeans | `javaee-endorsed-api-6.0`, `jsf20`, `jstl11`, `PostgreSQLDriver` | `nbproject/project.properties` | Dependen del IDE, no son portables ni reproducibles fuera de NetBeans | `jakarta.jakartaee-web-api` 10.0.0 con alcance `provided` |
| Servidor objetivo | Tomcat 7, plataforma `1.6-web` | `j2ee.server.type=Tomcat`, `META-INF/context.xml` (`antiJARLocking`) | Servidor al final de su vida útil. `context.xml` es específico de Tomcat | GlassFish 7.1.1 y `glassfish-web.xml` con el context-root |
| Sistema de build | Ant generado por NetBeans (`build-impl.xml`, `genfiles.properties`) | `nbproject/`, `build.xml` | No se puede compilar ni probar fuera del IDE ni en integración continua | Maven (estructura estándar y WAR) |
| Base de datos | Scripts para PostgreSQL con BD en `LATIN1` | `creacion.sql`, `llenado.sql` | Codificación inconsistente: caracteres rotos (por ejemplo "Ofimática") en `llenado.sql` | Scripts en UTF-8 y BD con `ENCODING 'UTF8'` |

## 2.1 APIs de Java obsoletas

La salida de `jdeprscan --release 17` (Anexo A) señala en `modelo.AccesoDatos`:

| API | Estado en Java 17 | Dónde | Acción |
|-----------------------------|---------------------|-----------------|---------------------------|
| `new Float(..)`, `new Long(..)`, `new Integer(..)`, `new Double(..)` | Obsoleto *para eliminación* (`forRemoval=true`) | `convierteAVector` | `Float.valueOf`, `Long.valueOf`, etc. |
| `Object.finalize()` sobrescrito | Obsoleto | `finalize()` de `AccesoDatos` | Eliminar. Ya existe `desconectar()` explícito |

Hallazgos de revisión manual (no los lista `jdeprscan`):

- `Class.forName("org.postgresql.Driver").newInstance()` en `conectar()`. `Class.newInstance()` está obsoleto desde Java 9 y con JDBC 4 la carga del driver es automática.
- Colecciones sin tipo (`Vector` crudo) en `AccesoDatos`, `Usuario`, `Articulo` y `Cliente`.
- Recursos JDBC cerrados a mano, sin `try-with-resources`.

Ninguna de estas APIs impide compilar con `--release 17`. Producen advertencias y se limpian en la Fase 2 sin cambiar el comportamiento.

## Anexo A. Salida de las herramientas

```
$ jdeprscan --release 17 --class-path jsf-api.jar build/web/WEB-INF/classes
class modelo/AccesoDatos uses deprecated method java/lang/Float::<init>(F)V (forRemoval=true)
class modelo/AccesoDatos uses deprecated method java/lang/Long::<init>(J)V (forRemoval=true)
class modelo/AccesoDatos uses deprecated method java/lang/Integer::<init>(I)V (forRemoval=true)
class modelo/AccesoDatos uses deprecated method java/lang/Double::<init>(D)V (forRemoval=true)
class modelo/AccesoDatos overrides deprecated method java/lang/Object::finalize()V

$ jdeps -verbose:package -cp "WEB-INF/lib/*" build/web/WEB-INF/classes   (extracto)
modelo.filtro      -> javax.servlet             (no incluido en el classpath)
modelo.filtro      -> javax.servlet.http        (no incluido en el classpath)
modelo.jbs         -> javax.faces.bean          jsf-api.jar
modelo.jbs         -> javax.faces.context       jsf-api.jar
modelo.jbs         -> javax.servlet.http        (no incluido en el classpath)
modelo.validadores -> javax.faces.application   jsf-api.jar
modelo.validadores -> javax.faces.component     jsf-api.jar
modelo.validadores -> javax.faces.context       jsf-api.jar
modelo.validadores -> javax.faces.validator     jsf-api.jar
```
