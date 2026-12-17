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
