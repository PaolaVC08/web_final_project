#!/usr/bin/env bash
# Fase 3, commit 2: el bean ConsultaArticulos guarda el estado de filtros y página (@ViewScoped).
# Ejecutar desde la RAÍZ del repo, DESPUÉS del commit 1 de la Fase 3. No hace commit.
set -euo pipefail

F=src/main/java/modelo/jbs/ConsultaArticulos.java
[ -f "$F" ] || { echo "ERROR: no encuentro $F (¿raíz del repo?)"; exit 1; }
[ -f src/main/java/modelo/Pagina.java ] || { echo "ERROR: falta modelo/Pagina.java. Aplica antes fase3-c1-datos.sh"; exit 1; }
grep -q "ViewScoped" "$F" && { echo "ERROR: este commit ya está aplicado"; exit 1; }
if ! git diff --quiet || ! git diff --cached --quiet; then
  echo "ERROR: hay cambios sin commit. Haz commit del paso anterior primero."; exit 1
fi

cat > "$F" <<'JAVA'
package modelo.jbs;

import java.io.Serializable;
import java.util.ArrayList;
import java.util.List;
import jakarta.faces.application.FacesMessage;
import jakarta.faces.context.FacesContext;
import jakarta.faces.view.ViewScoped;
import jakarta.inject.Named;
import modelo.Articulo;
import modelo.FiltroArticulos;
import modelo.Pagina;

/**
 * Catálogo con filtros y paginación. @ViewScoped: el estado (filtros y página actual)
 * se conserva mientras el usuario permanece en la pantalla, y se reinicia al volver a entrar.
 */
@Named("oConsArticulos")
@ViewScoped
public class ConsultaArticulos implements Serializable {
    private static final long serialVersionUID = 1L;
    private static final int TAMANIO_INICIAL = 5;

    private FiltroArticulos filtro = new FiltroArticulos();
    private int numeroPagina = 1;
    private int tamanio = TAMANIO_INICIAL;
    private Pagina<Articulo> pagina = null;
    private List<String> tipos = null;

    public FiltroArticulos getFiltro() { return filtro; }

    public int getTamanio() { return tamanio; }
    public void setTamanio(int tamanio) {
        if (tamanio > 0) {
            this.tamanio = tamanio;
        }
    }

    /** Artículos de la página actual (es lo que muestra la tabla). */
    public List<Articulo> getLista() {
        return getPagina().getElementos();
    }

    /** Página actual con sus datos de paginación; se consulta la primera vez que se pide. */
    public Pagina<Articulo> getPagina() {
        if (pagina == null) {
            try {
                pagina = new Articulo().buscarPagina(filtro, numeroPagina, tamanio);
                numeroPagina = pagina.getNumero();
            } catch (Exception e) {
                e.printStackTrace();
                pagina = new Pagina<Articulo>(new ArrayList<Articulo>(), 0, 1, tamanio);
            }
        }
        return pagina;
    }

    /** Tipos disponibles para el filtro por tipo. */
    public List<String> getTipos() {
        if (tipos == null) {
            try {
                tipos = new Articulo().buscarTipos();
            } catch (Exception e) {
                e.printStackTrace();
                tipos = new ArrayList<String>();
            }
        }
        return tipos;
    }

    /** Aplica los filtros y vuelve a la primera página. */
    public String buscar() {
        if (filtro.isRangoInvertido()) {
            FacesContext.getCurrentInstance().addMessage(null, new FacesMessage(
                    FacesMessage.SEVERITY_ERROR, "El precio mínimo no puede ser mayor que el máximo", null));
            return null;
        }
        numeroPagina = 1;
        pagina = null;
        return null;
    }

    /** Quita los filtros: se recarga la pantalla con un estado nuevo. */
    public String limpiar() {
        return "consultarCatalogo?faces-redirect=true";
    }

    public String anterior() {
        if (getPagina().isHayAnterior()) {
            numeroPagina = pagina.getNumero() - 1;
            pagina = null;
        }
        return null;
    }

    public String siguiente() {
        if (getPagina().isHaySiguiente()) {
            numeroPagina = pagina.getNumero() + 1;
            pagina = null;
        }
        return null;
    }
}
JAVA

git add -A
echo "Listo. Compila con:  mvn -q clean package"
