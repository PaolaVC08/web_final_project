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
