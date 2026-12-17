# SOFT W-LEARN (proyectoUII)

Tienda de software hecha originalmente en 2012 con JSF 2.1.1 + Facelets + JDBC + PostgreSQL (Ant/NetBeans/Tomcat 7).
Este repositorio contiene la **migración a Java 17 y Jakarta EE 10** (GlassFish 7.1.1) y una **nueva funcionalidad**:
filtros y paginación del catálogo.

## Autoría
- Equipo: _completa aquí los nombres de las integrantes_.
- Repositorio base del trabajo individual: este repo. El trabajo del equipo se integra con crédito en el historial de commits.
- Herramientas usadas: Maven, JUnit 5, Docker (PostgreSQL), GlassFish 7.1.1. Se usó un asistente de IA (Claude) como apoyo
  para el diagnóstico, los scripts de migración y las pruebas; los cambios fueron revisados y ejecutados por el equipo.

## Requisitos
- JDK 17
- Maven 3.9+
- PostgreSQL 16 (o Docker)
- GlassFish 7.1.1 (Jakarta EE 10)

## Base de datos
Con Docker:
```bash
docker compose up -d
```
Sin Docker (si ya tienes PostgreSQL en el puerto 5432):
```bash
sudo -u postgres psql -c "CREATE DATABASE tiendasw ENCODING 'UTF8' TEMPLATE template0;"
sudo -u postgres psql -d tiendasw -f db/01-creacion.sql
sudo -u postgres psql -d tiendasw -f db/02-llenado.sql
sudo -u postgres psql -d tiendasw -f db/03-demo-catalogo.sql   # datos extra para ver la paginación
```
La aplicación se conecta a `jdbc:postgresql://localhost/tiendasw` con el usuario `usrtiendasw` (contraseña `usrtiendasw`),
definido en `AccesoDatos`.

## Compilar y desplegar
```bash
mvn clean package
asadmin start-domain
asadmin deploy --force target/proyectoUII.war
```
Abrir `http://localhost:8080/proyectoUII/`.

Usuarios de prueba: administrador `admin` / `123456`; cliente `opp026` / `123456`.

## Nueva funcionalidad: filtros y paginación
En **Consultar catálogo** puedes filtrar por nombre, marca, tipo y rango de precio, y elegir 5, 10 o 20 artículos por página.
Los filtros se aplican en la base de datos con `PreparedStatement` (sin concatenar texto del usuario), con `LIKE` que
ignora mayúsculas y trata `%`, `_` y `\` de forma literal.

## Pruebas
```bash
mvn test      # pruebas unitarias (no requieren base de datos)
mvn verify    # unitarias + integración (requieren la base tiendasw; si no hay, se omiten)
```

## Estructura
```
src/main/java/modelo        modelo y acceso a datos (Articulo, FiltroArticulos, Pagina, AccesoDatos...)
src/main/java/modelo/jbs    beans CDI (LoginJB, Identificado, ConsultaArticulos, EdicionArticulo)
src/main/webapp             vistas Facelets y descriptores (WEB-INF)
src/test/java               pruebas
db/                         scripts SQL
docs/                       informe de diagnóstico y verificación de paridad
```

## Decisiones de migración
- Se migró primero a CDI y después a Jakarta (`javax` → `jakarta`), para que cada commit compile.
- `Identificado` se inyecta con `@Inject` porque, con CDI, ya no se puede crear a mano y guardarlo en `HttpSession`.
- Detalles y justificación: `docs/informe-diagnostico.pdf` y `CHANGELOG.md`.

## Historial de cambios
Ver [CHANGELOG.md](CHANGELOG.md).
