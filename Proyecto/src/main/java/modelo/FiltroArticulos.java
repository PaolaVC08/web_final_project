package modelo;

import java.io.Serializable;
import java.util.List;

/**
 * Criterios de búsqueda del catálogo. Un criterio nulo o en blanco no filtra.
 * Los valores nunca se concatenan al SQL: construirCondiciones() devuelve el
 * texto con signos ? y llena la lista de parámetros en el mismo orden.
 */
public class FiltroArticulos implements Serializable {
    private static final long serialVersionUID = 1L;

    private String nombre;
    private String marca;
    private String tipo;
    private Float precioMin;
    private Float precioMax;

    public String getNombre() { return nombre; }
    public void setNombre(String nombre) { this.nombre = nombre; }
    public String getMarca() { return marca; }
    public void setMarca(String marca) { this.marca = marca; }
    public String getTipo() { return tipo; }
    public void setTipo(String tipo) { this.tipo = tipo; }
    public Float getPrecioMin() { return precioMin; }
    public void setPrecioMin(Float precioMin) { this.precioMin = precioMin; }
    public Float getPrecioMax() { return precioMax; }
    public void setPrecioMax(Float precioMax) { this.precioMax = precioMax; }

    /** Deja el filtro sin criterios. */
    public void limpiar() {
        nombre = null;
        marca = null;
        tipo = null;
        precioMin = null;
        precioMax = null;
    }

    /** @return true si no hay ningún criterio activo */
    public boolean isVacio() {
        return !hayTexto(nombre) && !hayTexto(marca) && !hayTexto(tipo)
                && precioMin == null && precioMax == null;
    }

    /** @return true si el rango de precios está invertido (mínimo mayor que máximo) */
    public boolean isRangoInvertido() {
        return precioMin != null && precioMax != null && precioMin.floatValue() > precioMax.floatValue();
    }

    /**
     * Genera las condiciones SQL adicionales (cada una empieza con " and ") y
     * agrega a params los valores correspondientes, en el orden de los signos ?.
     */
    public String construirCondiciones(List<Object> params) {
        StringBuilder sb = new StringBuilder();
        if (hayTexto(nombre)) {
            sb.append(" and lower(nombre) like lower(?) escape '\\'");
            params.add("%" + escapar(nombre.trim()) + "%");
        }
        if (hayTexto(marca)) {
            sb.append(" and lower(marca) like lower(?) escape '\\'");
            params.add("%" + escapar(marca.trim()) + "%");
        }
        if (hayTexto(tipo)) {
            sb.append(" and tipo = ?");
            params.add(tipo.trim());
        }
        if (precioMin != null) {
            sb.append(" and precio >= ?");
            params.add(precioMin);
        }
        if (precioMax != null) {
            sb.append(" and precio <= ?");
            params.add(precioMax);
        }
        return sb.toString();
    }

    /** Escapa \, % y _ para que el texto del usuario se busque literalmente en un LIKE. */
    static String escapar(String texto) {
        return texto.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_");
    }

    private static boolean hayTexto(String s) {
        return s != null && !s.trim().isEmpty();
    }
}
