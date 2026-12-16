# 4. Componentes que requieren cambios

## 4.1 Managed beans

Los 4 beans usan `@ManagedBean`, eliminado en Jakarta Faces 4.0. Se migran a CDI (`@Named` y un ámbito de `jakarta.enterprise.context`), con el **mismo nombre EL** para no tocar las páginas.

| Bean (clase) | Nombre EL | Ámbito actual | Ámbito CDI | Usos en XHTML | Cambios y riesgos |
|------------|-----------|-----------|-----------|-----|---------------------------------|
| `LoginJB` | `oLogin` | request | `@RequestScoped` | 8 | **Riesgo alto.** `login()` crea `new Identificado()` y lo guarda a mano con `session.setAttribute("oIdentificado", …)`. Con `@ManagedBean` eso coincide con el bean de sesión. Con CDI **no**: el bean de sesión seguiría vacío y nadie quedaría identificado. Debe recibir `@Inject Identificado` y llamar `setUsuario(..)` |
| `Identificado` | `oIdentificado` | session | `@SessionScoped` | 39 | Guarda un `Usuario` que no es `Serializable`, y CDI exige serialización en ámbito de sesión. Expone `isIdentificado`, `isCliente` e `isAdministrador`, que gobiernan el menú y los botones |
| `ConsultaArticulos` | `oConsArticulos` | request | `@RequestScoped` | 2 | Riesgo bajo. Devuelve `Articulo[]` desde `buscarTodos()` |
| `EdicionArticulo` | `oEdicion` | session | `@SessionScoped` | 52 | Guarda un `Articulo` (no serializable) que a su vez referencia a `AccesoDatos`, que contiene una `java.sql.Connection`. Hay que hacer `Articulo`, `Usuario` y `Cliente` serializables y marcar `oAD` como `transient` |

Adicionalmente: ninguno de los beans tiene `faces-config.xml` ni `beans.xml`. Sin `beans.xml` CDI no los descubre.

## 4.2 Validadores y filtro

| Clase | Función | Cambio necesario |
|---------------|----------------------|----------------------------|
| `ValidarUsuarioNombre` | Valida `[a-zA-Z0-9]{3,20}` en el login | Solo imports a `jakarta.faces.*`. `@FacesValidator("modelo.ValidarUsuarioNombre")` sigue funcionando |
| `ValidarUsuarioPsswd` | Valida la contraseña en el login | Solo imports |
| `ValidarFechaSalida` | Valida el formato de fecha del artículo | Solo imports |
| `FiltroAcceso` | Redirige a `../index.xhtml` si no hay `oIdentificado` en la sesión | Imports a `jakarta.servlet.*`. **No está registrado** (ni en `web.xml` ni con `@WebFilter`), por lo que hoy no se ejecuta. Si se registra, debe leer `Identificado` desde CDI, no por atributo de sesión |

## 4.3 Descriptores XML y de configuración

| Archivo | Estado actual | Cambio | Prioridad |
|-------------|---------------------|--------------------------|----|
| `WEB-INF/web.xml` | Versión 3.0, namespace `java.sun.com`, `javax.faces.*`. Mapeo `/faces/*`, bienvenida `faces/index.xhtml`, sesión 30 min | Versión 6.0 y `jakarta.faces.*`. **Conservar** el mapeo y la bienvenida (paridad) | Alta |
| `WEB-INF/faces-config.xml` | **No existe** | Crear con la versión 4.0 (recomendado, sin reglas por ahora) | Media |
| `WEB-INF/beans.xml` | **No existe** | Crear con `bean-discovery-mode="all"`. Indispensable para CDI | Alta |
| `WEB-INF/glassfish-web.xml` | No existe | Crear con `context-root /proyectoUII` | Media |
| `META-INF/context.xml` | Específico de Tomcat | Eliminar | Baja |
| `build.xml`, `nbproject/`, `src/conf/MANIFEST.MF` | Ant de NetBeans | Reemplazar por `pom.xml` | Alta |

**Navegación.** Sin `faces-config.xml`, las salidas `"index"`, `"consultarCatalogo"` y `"articuloEdicion"` funcionan por navegación implícita (existen esas páginas). Las salidas `"failure"` y `"error"` (en `LoginJB` y `EdicionArticulo`) **no tienen página ni regla**, por lo que el usuario se queda en la misma vista sin mensaje. Es el comportamiento original y se conserva.

## 4.4 Plantillas y páginas XHTML

De los 16 archivos XHTML, **13 se migran** y **3 se eliminan** (duplicados o sin uso).

| Archivo | Rol | `c:` (JSTL) | `${}` | Observaciones | Acción |
|--------------------|------------|----|----|-----------------------------|------|
| `index.xhtml` | Página de inicio | no | 0 | Usa `plantillaIndex` | Migrar namespaces |
| `login.xhtml` | Login | sí | 8 | `c:choose`, validadores propios, `validateLength` | Namespaces, JSTL y `${}` a `#{}` |
| `consultarCatalogo.xhtml` | Catálogo (público) | sí | 0 | `dataTable`, `convertNumber`, `convertDateTime` (patrón `yyy-MM-dd`) | Namespaces, JSTL |
| `articuloEdicion.xhtml` | Alta, modificación y baja | sí | 5 | `c:choose` por operación y rol, `ValidarFechaSalida`, patrones `YYYY-MM-dd` | Namespaces, JSTL y `${}` |
| `registrarCliente.xhtml` | Registro de clientes | no | 0 | **Incompleto**: sin bean, sin enlace en el menú (comentado), con texto de prueba | Migrar namespaces. Fuera del alcance funcional |
| `consultarCatalogo_1.xhtml` | Copia de respaldo | no | 0 | Sin referencias | **Eliminar** |
| `consultarCatalogo_2.xhtml` | Copia de respaldo | sí | 18 | Apunta a salidas inexistentes (`usuarioEdicion`, `clienteRegistrado`, `compraRealizada.html`) | **Eliminar** |
| `templates/plantilla.xhtml` | Plantilla principal | no | 0 | Define `ui:insert name="cuerpo"` | Namespaces |
| `templates/plantillaIndex.xhtml` | Plantilla de inicio | no | 0 | Incluye `top.xhtml` | Namespaces |
| `templates/menu.xhtml` | Menú | sí | 4 | Muestra Login o Logout según `oIdentificado` | Namespaces, JSTL, `${}` |
| `templates/right.xhtml` | Barra lateral | no | 0 | Incluye `login.xhtml` solo en un comentario | Namespaces |
| `templates/top.xhtml`, `bottom.xhtml`, `encabezado.xhtml`, `pie.xhtml` | Fragmentos | no | 0 | Solo `h:graphicImage` y `h:outputText` | Namespaces |
| `templates/login.xhtml` | Formulario de login en plantilla | sí | 10 | **Sin uso**: su `ui:include` está comentado | **Eliminar** |

Observaciones transversales:

- **Mezcla de `${}` y `#{}`.** Hay 5 archivos con `${...}` (evaluación inmediata) y `#{...}` (diferida) en la misma página. Es la fuente típica de diferencias entre implementaciones. Se unifica a `#{}` y se verifica con las pruebas de paridad.
- **Atributo `class` en componentes `h:*`.** Hay 91 usos de `class=` sobre componentes Faces (por ejemplo `<h:inputText class="fondo">`) y solo 1 de `styleClass`. El atributo estándar de Faces es `styleClass`. Su efecto depende de la implementación, por eso se verifica visualmente que los estilos se conserven.
- **Patrones de fecha.** `YYYY-MM-dd` (año de semana) y `yyy-MM-dd` en `convertDateTime` son defectos latentes. Se documentan y **no se corrigen** en la Fase 2.
- **Recursos duplicados.** Hay copias `_1` de CSS, JavaScript e imágenes y las carpetas `images`/`images2` casi idénticas. No requieren cambio de código, solo limpieza.
