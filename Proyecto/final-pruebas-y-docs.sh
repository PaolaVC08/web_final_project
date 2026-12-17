#!/usr/bin/env bash
# Commit final: pruebas (unitarias + integración), verificación de paridad, README y CHANGELOG.
# Ejecutar desde la RAÍZ del repo, con los commits 1-3 de la Fase 3 ya hechos. No hace commit.
set -euo pipefail

[ -f pom.xml ] && [ -d src/main/java/modelo ] || { echo "ERROR: ejecuta desde la raíz del repo"; exit 1; }
[ -f src/main/java/modelo/Pagina.java ] || { echo "ERROR: falta la Fase 3 (fase3-c1..c3)"; exit 1; }
[ -f src/test/java/modelo/PaginaTest.java ] && { echo "ERROR: este commit ya está aplicado"; exit 1; }
if ! git diff --quiet || ! git diff --cached --quiet; then
  echo "ERROR: hay cambios sin commit. Haz commit del paso anterior primero."; exit 1
fi

mkdir -p src/test/java/modelo src/test/java/modelo/jbs docs/capturas

# ---------------------------------------------------------------- pom
python3 -I - <<'PY'
p = "pom.xml"
s = open(p, encoding="utf-8", newline="").read()
nl = "\r\n" if "\r\n" in s else "\n"
s = s.replace("\r\n", "\n")
if "junit-jupiter" in s:
    raise SystemExit("ERROR: el pom ya tiene JUnit")
dep = """        <!-- Pruebas -->
        <dependency>
            <groupId>org.junit.jupiter</groupId>
            <artifactId>junit-jupiter</artifactId>
            <version>5.10.2</version>
            <scope>test</scope>
        </dependency>
    </dependencies>"""
if s.count("    </dependencies>") != 1:
    raise SystemExit("ERROR: no encontré </dependencies> único")
s = s.replace("    </dependencies>", dep)
plug = """            <plugin>
                <groupId>org.apache.maven.plugins</groupId>
                <artifactId>maven-surefire-plugin</artifactId>
                <version>3.2.5</version>
            </plugin>
            <plugin>
                <groupId>org.apache.maven.plugins</groupId>
                <artifactId>maven-failsafe-plugin</artifactId>
                <version>3.2.5</version>
                <executions>
                    <execution>
                        <goals>
                            <goal>integration-test</goal>
                            <goal>verify</goal>
                        </goals>
                    </execution>
                </executions>
            </plugin>
        </plugins>"""
if s.count("        </plugins>") != 1:
    raise SystemExit("ERROR: no encontré </plugins> único")
s = s.replace("        </plugins>", plug)
open(p, "w", encoding="utf-8", newline="").write(s.replace("\n", nl))
print("   ok pom.xml")
PY

# ---------------------------------------------------------------- pruebas unitarias
cat > src/test/java/modelo/FiltroArticulosTest.java <<'EOF'
package modelo;

import static org.junit.jupiter.api.Assertions.*;

import java.util.ArrayList;
import java.util.List;
import org.junit.jupiter.api.Test;

class FiltroArticulosTest {

    @Test
    void filtroNuevoEstaVacioYNoGeneraCondiciones() {
        FiltroArticulos f = new FiltroArticulos();
        List<Object> params = new ArrayList<>();
        assertTrue(f.isVacio());
        assertEquals("", f.construirCondiciones(params));
        assertTrue(params.isEmpty());
    }

    @Test
    void textoEnBlancoNoFiltra() {
        FiltroArticulos f = new FiltroArticulos();
        f.setNombre("   ");
        f.setMarca("");
        f.setTipo("  ");
        assertTrue(f.isVacio());
        assertEquals("", f.construirCondiciones(new ArrayList<>()));
    }

    @Test
    void cadaCriterioAgregaUnaCondicionYUnParametroEnOrden() {
        FiltroArticulos f = new FiltroArticulos();
        f.setNombre("office");
        f.setMarca("micro");
        f.setTipo("Seguridad");
        f.setPrecioMin(100f);
        f.setPrecioMax(500f);
        List<Object> params = new ArrayList<>();
        String sql = f.construirCondiciones(params);

        assertEquals(5, params.size());
        assertEquals("%office%", params.get(0));
        assertEquals("%micro%", params.get(1));
        assertEquals("Seguridad", params.get(2));
        assertEquals(100f, params.get(3));
        assertEquals(500f, params.get(4));
        assertEquals(5, sql.chars().filter(c -> c == '?').count());
        assertFalse(f.isVacio());
    }

    @Test
    void elTextoDelUsuarioNuncaQuedaEnElSql() {
        FiltroArticulos f = new FiltroArticulos();
        f.setNombre("x' OR '1'='1");
        List<Object> params = new ArrayList<>();
        String sql = f.construirCondiciones(params);
        assertFalse(sql.contains("OR '1'"), "el valor del usuario no debe concatenarse");
        assertEquals("%x' OR '1'='1%", params.get(0));
    }

    @Test
    void escapaComodinesDeLike() {
        assertEquals("100\\%", FiltroArticulos.escapar("100%"));
        assertEquals("O\\_fice", FiltroArticulos.escapar("O_fice"));
        assertEquals("a\\\\b", FiltroArticulos.escapar("a\\b"));
    }

    @Test
    void detectaRangoInvertido() {
        FiltroArticulos f = new FiltroArticulos();
        f.setPrecioMin(500f);
        f.setPrecioMax(100f);
        assertTrue(f.isRangoInvertido());
        f.setPrecioMax(500f);
        assertFalse(f.isRangoInvertido());
        f.setPrecioMax(null);
        assertFalse(f.isRangoInvertido());
    }

    @Test
    void limpiarDejaElFiltroVacio() {
        FiltroArticulos f = new FiltroArticulos();
        f.setNombre("a");
        f.setMarca("b");
        f.setTipo("c");
        f.setPrecioMin(1f);
        f.setPrecioMax(2f);
        f.limpiar();
        assertTrue(f.isVacio());
        assertNull(f.getPrecioMin());
    }
}
EOF

cat > src/test/java/modelo/PaginaTest.java <<'EOF'
package modelo;

import static org.junit.jupiter.api.Assertions.*;

import java.util.Arrays;
import java.util.Collections;
import org.junit.jupiter.api.Test;

class PaginaTest {

    @Test
    void calculaTotalDePaginas() {
        assertEquals(0, Pagina.totalPaginas(0, 5));
        assertEquals(1, Pagina.totalPaginas(5, 5));
        assertEquals(2, Pagina.totalPaginas(6, 5));
        assertEquals(4, Pagina.totalPaginas(16, 5));
    }

    @Test
    void primeraPaginaNoTieneAnterior() {
        Pagina<String> p = new Pagina<>(Arrays.asList("a", "b", "c", "d", "e"), 16, 1, 5);
        assertFalse(p.isHayAnterior());
        assertTrue(p.isHaySiguiente());
        assertEquals(1, p.getDesde());
        assertEquals(5, p.getHasta());
    }

    @Test
    void ultimaPaginaNoTieneSiguienteYPuedeSerCorta() {
        Pagina<String> p = new Pagina<>(Arrays.asList("p"), 16, 4, 5);
        assertTrue(p.isHayAnterior());
        assertFalse(p.isHaySiguiente());
        assertEquals(16, p.getDesde());
        assertEquals(16, p.getHasta());
    }

    @Test
    void sinResultadosEstaVacia() {
        Pagina<String> p = new Pagina<>(Collections.<String>emptyList(), 0, 1, 5);
        assertTrue(p.isVacia());
        assertEquals(0, p.getTotalPaginas());
        assertEquals(0, p.getDesde());
        assertEquals(0, p.getHasta());
        assertFalse(p.isHaySiguiente());
    }

    @Test
    void tamanioInvalidoLanzaExcepcion() {
        assertThrows(IllegalArgumentException.class,
                () -> new Pagina<String>(Collections.<String>emptyList(), 0, 1, 0));
    }
}
EOF

cat > src/test/java/modelo/jbs/IdentificadoTest.java <<'EOF'
package modelo.jbs;

import static org.junit.jupiter.api.Assertions.*;

import modelo.Cliente;
import modelo.Usuario;
import org.junit.jupiter.api.Test;

/** Reglas de rol que usan las vistas (rendered="#{oIdentificado.cliente}", etc.). */
class IdentificadoTest {

    @Test
    void sinUsuarioNoEstaIdentificado() throws Exception {
        Identificado i = new Identificado();
        assertFalse(i.isIdentificado());
        assertFalse(i.isCliente());
        assertFalse(i.isAdministrador());
    }

    @Test
    void usuarioSimpleEsAdministrador() throws Exception {
        Identificado i = new Identificado();
        i.setUsuario(new Usuario());
        assertTrue(i.isIdentificado());
        assertTrue(i.isAdministrador());
        assertFalse(i.isCliente());
    }

    @Test
    void clienteEsClienteYNoAdministrador() throws Exception {
        Identificado i = new Identificado();
        i.setUsuario(new Cliente());
        assertTrue(i.isIdentificado());
        assertTrue(i.isCliente());
        assertFalse(i.isAdministrador());
    }
}
EOF

# ---------------------------------------------------------------- integración (BD real)
cat > src/test/java/modelo/ArticuloBusquedaIT.java <<'EOF'
package modelo;

import static org.junit.jupiter.api.Assertions.*;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;

/**
 * Pruebas de integración contra PostgreSQL (base tiendasw cargada con db/01, 02 y 03).
 * Si no hay base disponible se OMITEN (no fallan). Se ejecutan con: mvn verify
 */
class ArticuloBusquedaIT {

    private static boolean hayBD;

    @BeforeAll
    static void verificarBD() {
        try {
            AccesoDatos ad = new AccesoDatos();
            ad.conectar();
            ad.desconectar();
            hayBD = true;
        } catch (Throwable t) {
            hayBD = false;
        }
    }

    private Pagina<Articulo> buscar(FiltroArticulos f, int pagina, int tam) throws Exception {
        assumeTrue(hayBD, "No hay base de datos tiendasw disponible: prueba omitida");
        return new Articulo().buscarPagina(f, pagina, tam);
    }

    @Test
    void sinFiltrosCoincideConBuscarTodos() throws Exception {
        Pagina<Articulo> p = buscar(new FiltroArticulos(), 1, 1000);
        assertEquals(new Articulo().buscarTodos().length, p.getTotal());
        assertEquals(p.getTotal(), p.getElementos().size());
    }

    @Test
    void laPaginacionRecorreTodosLosArticulosSinRepetir() throws Exception {
        Pagina<Articulo> primera = buscar(new FiltroArticulos(), 1, 3);
        Set<String> claves = new HashSet<>();
        for (int n = 1; n <= primera.getTotalPaginas(); n++) {
            Pagina<Articulo> p = buscar(new FiltroArticulos(), n, 3);
            assertTrue(p.getElementos().size() <= 3);
            for (Articulo a : p.getElementos()) {
                assertTrue(claves.add(a.getClave()), "repetido: " + a.getClave());
            }
        }
        assertEquals(primera.getTotal(), claves.size());
    }

    @Test
    void paginaFueraDeRangoSeAjustaALaUltima() throws Exception {
        Pagina<Articulo> p = buscar(new FiltroArticulos(), 9999, 5);
        assertEquals(p.getTotalPaginas(), p.getNumero());
        assertFalse(p.getElementos().isEmpty());
    }

    @Test
    void filtroPorMarcaIgnoraMayusculasYSoloDevuelveEsaMarca() throws Exception {
        FiltroArticulos f = new FiltroArticulos();
        f.setMarca("MICROSOFT");
        Pagina<Articulo> p = buscar(f, 1, 100);
        assertTrue(p.getTotal() > 0);
        for (Articulo a : p.getElementos()) {
            assertTrue(a.getMarca().toLowerCase().contains("microsoft"));
        }
    }

    @Test
    void filtroPorRangoDePrecioRespetaLosLimites() throws Exception {
        FiltroArticulos f = new FiltroArticulos();
        f.setPrecioMin(1000f);
        f.setPrecioMax(5000f);
        Pagina<Articulo> p = buscar(f, 1, 100);
        for (Articulo a : p.getElementos()) {
            assertTrue(a.getPrecio() >= 1000f && a.getPrecio() <= 5000f, a.getClave());
        }
    }

    @Test
    void filtroPorTipoDevuelveSoloEseTipoYLosTiposSeListan() throws Exception {
        assumeTrue(hayBD, "No hay base de datos tiendasw disponible: prueba omitida");
        List<String> tipos = new Articulo().buscarTipos();
        assertFalse(tipos.isEmpty());
        FiltroArticulos f = new FiltroArticulos();
        f.setTipo(tipos.get(0));
        Pagina<Articulo> p = buscar(f, 1, 100);
        assertTrue(p.getTotal() > 0);
        for (Articulo a : p.getElementos()) {
            assertEquals(tipos.get(0), a.getTipo());
        }
    }

    @Test
    void intentosDeInyeccionSeTratanComoTextoLiteral() throws Exception {
        List<String> ataques = new ArrayList<>();
        ataques.add("x' OR '1'='1");
        ataques.add("'; DROP TABLE articulo; --");
        ataques.add("100%");
        ataques.add("O_fice");
        for (String ataque : ataques) {
            FiltroArticulos f = new FiltroArticulos();
            f.setNombre(ataque);
            assertEquals(0, buscar(f, 1, 5).getTotal(), ataque);
        }
        // la tabla sigue existiendo
        assertTrue(buscar(new FiltroArticulos(), 1, 5).getTotal() > 0);
    }

    @Test
    void sinResultadosDevuelvePaginaVacia() throws Exception {
        FiltroArticulos f = new FiltroArticulos();
        f.setNombre("zzzz-no-existe-zzzz");
        Pagina<Articulo> p = buscar(f, 1, 5);
        assertTrue(p.isVacia());
        assertEquals(0, p.getTotalPaginas());
    }
}
EOF

# ---------------------------------------------------------------- docs
cat > docs/verificacion-paridad.md <<'EOF'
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
EOF

cat > CHANGELOG.md <<'EOF'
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
EOF

cat > README.md <<'EOF'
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
EOF

git add -A
echo "Listo. Ejecuta:  mvn -q clean package   y luego   mvn verify"
