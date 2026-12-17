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
