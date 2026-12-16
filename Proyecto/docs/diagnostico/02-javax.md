# 3. Paquetes `javax.*` que deben migrarse

Son **30 líneas de `import`** repartidas en **8 de las 14 clases** (los 4 managed beans, los 3 validadores y el filtro), más 2 propiedades en `web.xml` y los *namespaces* de 13 archivos XHTML. Las otras 6 clases (`AccesoDatos`, `Articulo`, `Cliente`, `Usuario`, `Venta`, `Direccion`) no usan `javax.*`. No hay uso de `javax.annotation`, `javax.persistence`, `javax.ejb` ni `javax.xml.bind`.

## 3.1 Código Java

| Paquete actual | Destino | Clases | Imports |
|----------------------|----------------------|------------------------|-----|
| `javax.faces.bean.ManagedBean`, `RequestScoped`, `SessionScoped` | **Sin equivalente en `jakarta.faces`**: Faces 4.0 eliminó los managed beans. Pasa a `jakarta.inject.Named` y `jakarta.enterprise.context.RequestScoped/SessionScoped` | `LoginJB`, `Identificado`, `ConsultaArticulos`, `EdicionArticulo` | 8 |
| `javax.faces.validator.FacesValidator`, `Validator`, `ValidatorException` | `jakarta.faces.validator.*` | `ValidarUsuarioNombre`, `ValidarUsuarioPsswd`, `ValidarFechaSalida` | 9 |
| `javax.faces.application.FacesMessage` | `jakarta.faces.application.FacesMessage` | los 3 validadores | 3 |
| `javax.faces.component.UIComponent` | `jakarta.faces.component.UIComponent` | los 3 validadores | 3 |
| `javax.faces.context.FacesContext` | `jakarta.faces.context.FacesContext` | los 3 validadores y `LoginJB` | 4 |
| `javax.servlet.*`, `javax.servlet.http.*` | `jakarta.servlet.*`, `jakarta.servlet.http.*` | `FiltroAcceso` (2, con comodín) y `LoginJB` (`HttpSession`) | 3 |
| **Total** | | **8 clases** | **30** |

## 3.2 Descriptores y cadenas de configuración

| Ubicación | Valor actual | Valor nuevo |
|--------------------|---------------------|-----------------------|
| `web.xml`, parámetro | `javax.faces.PROJECT_STAGE` | `jakarta.faces.PROJECT_STAGE` |
| `web.xml`, servlet | `javax.faces.webapp.FacesServlet` | `jakarta.faces.webapp.FacesServlet` |
| `web.xml`, raíz | `web-app` 3.0, namespace `http://java.sun.com/xml/ns/javaee` | `web-app` 6.0, namespace `https://jakarta.ee/xml/ns/jakartaee`, `web-app_6_0.xsd` |

## 3.3 Namespaces en plantillas XHTML

| Prefijo | Namespace actual | Namespace nuevo | Archivos que lo declaran |
|------|------------------------------|-----------------------|------|
| `h` | `http://java.sun.com/jsf/html` | `jakarta.faces.html` | 16 |
| `f` | `http://java.sun.com/jsf/core` | `jakarta.faces.core` | 7 |
| `ui` | `http://java.sun.com/jsf/facelets` | `jakarta.faces.facelets` | 10 |
| `c` | `http://java.sun.com/jsp/jstl/core` | `jakarta.tags.core` | 6 |

(El conteo incluye 2 duplicados y 1 plantilla sin uso, que se eliminan; ver sección 4.)

## 3.4 Qué hace y qué no hace Eclipse Transformer aquí

- **Sirve** para contrastar. Aplicado al `proyectoUII.war` original (binario) produce una versión `jakarta` contra la que comparar la migración manual.
- **No resuelve** lo principal: `@ManagedBean` no tiene reemplazo de paquete, requiere reescritura a CDI (sección 4.1).
- Los cambios en fuentes `.java` y `.xhtml` se hacen con reemplazo dirigido (`sed` o refactor del IDE) y se **revisan uno por uno**, como exige la actividad.
