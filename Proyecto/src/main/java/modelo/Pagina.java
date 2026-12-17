package modelo;

import java.io.Serializable;
import java.util.ArrayList;
import java.util.List;

/** Una página de resultados junto con los datos necesarios para dibujar el paginador. */
public class Pagina<T> implements Serializable {
    private static final long serialVersionUID = 1L;

    private final ArrayList<T> elementos;
    private final long total;
    private final int numero;
    private final int tamanio;

    /**
     * @param elementos elementos de esta página
     * @param total     total de elementos que cumplen el filtro (todas las páginas)
     * @param numero    número de esta página (1 = primera)
     * @param tamanio   elementos por página (mayor que cero)
     */
    public Pagina(List<T> elementos, long total, int numero, int tamanio) {
        if (tamanio < 1) {
            throw new IllegalArgumentException("Pagina: el tamaño de página debe ser mayor que cero");
        }
        this.elementos = new ArrayList<T>(elementos);
        this.total = total;
        this.numero = numero;
        this.tamanio = tamanio;
    }

    /** Número de páginas necesarias para mostrar total elementos (0 si no hay ninguno). */
    public static int totalPaginas(long total, int tamanio) {
        if (total <= 0) {
            return 0;
        }
        return (int) ((total + tamanio - 1) / tamanio);
    }

    public List<T> getElementos() { return elementos; }
    public long getTotal() { return total; }
    public int getNumero() { return numero; }
    public int getTamanio() { return tamanio; }
    public int getTotalPaginas() { return totalPaginas(total, tamanio); }
    public boolean isVacia() { return total == 0; }
    public boolean isHayAnterior() { return numero > 1; }
    public boolean isHaySiguiente() { return numero < getTotalPaginas(); }

    /** Posición (1 = primero) del primer elemento de esta página; 0 si no hay resultados. */
    public long getDesde() {
        return total == 0 ? 0 : (long) (numero - 1) * tamanio + 1;
    }

    /** Posición (1 = primero) del último elemento de esta página; 0 si no hay resultados. */
    public long getHasta() {
        return total == 0 ? 0 : (long) (numero - 1) * tamanio + elementos.size();
    }
}
