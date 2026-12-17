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
