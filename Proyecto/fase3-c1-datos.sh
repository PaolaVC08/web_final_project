#!/usr/bin/env bash
# Fase 3, commit 1: capa de datos para filtrar y paginar el catálogo (consultas parametrizadas).
# Ejecutar desde la RAÍZ del repo, con la Fase 2 ya commiteada. No hace commit.
set -euo pipefail

[ -f src/main/java/modelo/Articulo.java ] || { echo "ERROR: no encuentro src/main/java/modelo/Articulo.java (¿raíz del repo?)"; exit 1; }
grep -q "buscarPagina" src/main/java/modelo/Articulo.java && { echo "ERROR: este commit ya está aplicado"; exit 1; }
if ! git diff --quiet || ! git diff --cached --quiet; then
  echo "ERROR: hay cambios sin commit. Haz commit del paso anterior primero."; exit 1
fi

echo "==> 1/4 Clases nuevas: FiltroArticulos y Pagina"
cat > src/main/java/modelo/FiltroArticulos.java <<'JAVA'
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
JAVA

cat > src/main/java/modelo/Pagina.java <<'JAVA'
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
JAVA

echo "==> 2/4 AccesoDatos: consulta parametrizada; Articulo: buscarPagina y buscarTipos"
python3 -I - <<'PY'
import sys

pending = {}

def load(p):
    if p in pending:
        return pending[p]
    raw = open(p, "rb").read().decode("utf-8", errors="surrogateescape")
    return raw.replace("\r\n", "\n"), "\r\n" in raw

def edit(p, pairs):
    s, crlf = load(p)
    for old, new in pairs:
        n = s.count(old)
        if n != 1:
            sys.exit(f"ERROR en {p}: esperaba 1 coincidencia y hallé {n} para:\n{old}\n(No se modificó ningún archivo.)")
        s = s.replace(old, new)
    pending[p] = (s, crlf)

def flush():
    for p, (s, crlf) in pending.items():
        if crlf:
            s = s.replace("\n", "\r\n")
        open(p, "wb").write(s.encode("utf-8", errors="surrogateescape"))
        print("   ok", p)

edit("src/main/java/modelo/AccesoDatos.java", [(
"    /**\n     * Realiza una petición de modificación de datos, retornando",
'''    /**
     * Consulta parametrizada: los valores viajan como parámetros del PreparedStatement
     * y nunca se concatenan al SQL, lo que evita la inyección SQL.
     * Devuelve el mismo formato que ejecutarConsulta(String).
     */
    public synchronized Vector ejecutarConsulta(String psQuery, Object... pvParametros) throws Exception {
        java.sql.PreparedStatement pstmt = null;
        ResultSet rset = null;
        Vector vrset = null;
        try {
            pstmt = oConexion.prepareStatement(psQuery);
            for (int i = 0; i < pvParametros.length; i++) {
                pstmt.setObject(i + 1, pvParametros[i]);
            }
            rset = pstmt.executeQuery();
            ResultSetMetaData rsmd = rset.getMetaData();
            vrset = convierteAVector(rset, rsmd, rsmd.getColumnCount());
        } finally {
            if (rset != null) {
                rset.close();
            }
            if (pstmt != null) {
                pstmt.close();
            }
        }
        return vrset;
    }

    /**
     * Realiza una petición de modificación de datos, retornando''')])

edit("src/main/java/modelo/Articulo.java", [
("import java.text.SimpleDateFormat;\nimport java.util.Date;\nimport java.util.Vector;",
 "import java.text.SimpleDateFormat;\nimport java.util.ArrayList;\nimport java.util.Date;\nimport java.util.List;\nimport java.util.Vector;"),
("    public boolean buscar() throws Exception {",
'''    private static final String COLUMNAS = "clave, nombre, marca, fechaSalida, tipo, precio, existencia,"
            + " requisitosHW, requisitosSW, descripcion, imagen, bajalogica";

    /**
     * Busca una página de artículos activos (bajalogica = 0) que cumplan el filtro,
     * ordenados por clave.
     * @param filtro criterios de búsqueda (null = sin criterios)
     * @param pagina número de página (1 = primera). Si excede el total se ajusta a la última.
     * @param tamanio artículos por página (mayor que cero)
     */
    public Pagina<Articulo> buscarPagina(FiltroArticulos filtro, int pagina, int tamanio) throws Exception {
        if (tamanio < 1) {
            throw new IllegalArgumentException("Articulo.buscarPagina: el tamaño de página debe ser mayor que cero");
        }
        FiltroArticulos oFiltro = (filtro == null) ? new FiltroArticulos() : filtro;
        List<Object> params = new ArrayList<Object>();
        String condiciones = oFiltro.construirCondiciones(params);
        Vector<Object> rstTotal = null;
        Vector<Object> rstPagina = null;
        long total = 0;
        int numero = Math.max(pagina, 1);

        AccesoDatos oADp = new AccesoDatos();
        oADp.conectar();
        try {
            rstTotal = oADp.ejecutarConsulta(
                    "select count(*) from articulo where bajalogica = 0" + condiciones, params.toArray());
            total = ((Double) ((Vector) rstTotal.elementAt(0)).elementAt(0)).longValue();
            numero = Math.min(numero, Math.max(Pagina.totalPaginas(total, tamanio), 1));

            List<Object> paramsPagina = new ArrayList<Object>(params);
            paramsPagina.add(Integer.valueOf(tamanio));
            paramsPagina.add(Long.valueOf((long) (numero - 1) * tamanio));
            rstPagina = oADp.ejecutarConsulta(
                    "select " + COLUMNAS + " from articulo where bajalogica = 0" + condiciones
                    + " order by clave limit ? offset ?", paramsPagina.toArray());
        } finally {
            oADp.desconectar();
        }

        List<Articulo> lista = new ArrayList<Articulo>();
        for (int i = 0; i < rstPagina.size(); i++) {
            lista.add(desdeFila((Vector) rstPagina.elementAt(i)));
        }
        return new Pagina<Articulo>(lista, total, numero, tamanio);
    }

    /** @return los tipos distintos de los artículos activos, ordenados (para el filtro por tipo) */
    public List<String> buscarTipos() throws Exception {
        Vector<Object> rst = null;
        AccesoDatos oADt = new AccesoDatos();
        oADt.conectar();
        try {
            rst = oADt.ejecutarConsulta("select distinct tipo from articulo where bajalogica = 0 order by tipo");
        } finally {
            oADt.desconectar();
        }
        List<String> tipos = new ArrayList<String>();
        for (int i = 0; i < rst.size(); i++) {
            tipos.add((String) ((Vector) rst.elementAt(i)).elementAt(0));
        }
        return tipos;
    }

    /** Convierte una fila de COLUMNAS en un Articulo. */
    private static Articulo desdeFila(Vector<Object> vRowTemp) {
        Articulo oArt = new Articulo();
        oArt.setClave(((String) vRowTemp.elementAt(0)));
        oArt.setNombre(((String) vRowTemp.elementAt(1)));
        oArt.setMarca(((String) vRowTemp.elementAt(2)));
        oArt.setFechaSalida(((Date) vRowTemp.elementAt(3)));
        oArt.setTipo(((String) vRowTemp.elementAt(4)));
        oArt.setPrecio(((Float) vRowTemp.elementAt(5)).floatValue());
        oArt.setExistencia(((Long) vRowTemp.elementAt(6)).intValue());
        oArt.setRequisitosHW(((String) vRowTemp.elementAt(7)));
        oArt.setRequisitosSW(((String) vRowTemp.elementAt(8)));
        oArt.setDescripcion(((String) vRowTemp.elementAt(9)));
        oArt.setImagen(((String) vRowTemp.elementAt(10)));
        oArt.setBajaLogica(((Integer) vRowTemp.elementAt(11)).intValue());
        return oArt;
    }

    public boolean buscar() throws Exception {''')])
flush()
PY

echo "==> 3/4 Datos de demostración para ver la paginación (db/03-demo-catalogo.sql)"
cat > db/03-demo-catalogo.sql <<'SQL'
-- Artículos adicionales de demostración (reutilizan las imágenes SW00001..SW00004).
-- Se puede ejecutar varias veces: las claves repetidas se ignoran.
--   psql -U postgres -d tiendasw -f db/03-demo-catalogo.sql
INSERT INTO articulo(clave, nombre, marca, fechasalida, tipo, precio, existencia, requisitosHW, requisitosSW, descripcion, imagen, bajaLogica) VALUES
('SW00005', 'Photoshop CS6',           'Adobe',        '2012-05-07', 'Diseño',     6999.00,  8, 'Procesador: 2 GHz',  'Windows 7 o superior', 'Editor de imágenes y fotografía digital.',       'SW00001', 0),
('SW00006', 'Norton Internet Security','Symantec',     '2012-09-01', 'Seguridad',   599.00, 40, 'Procesador: 1 GHz',  'Windows XP o superior','Antivirus con firewall y control parental.',      'SW00002', 0),
('SW00007', 'Kaspersky Total Security','Kaspersky',    '2013-03-10', 'Seguridad',   749.50, 25, 'Procesador: 1 GHz',  'Windows 7 o superior', 'Protección en tiempo real contra malware.',       'SW00003', 0),
('SW00008', 'Visual Studio 2012',      'Microsoft',    '2012-09-12', 'Desarrollo', 8990.00,  5, 'Procesador: 1.6 GHz','Windows 7 o superior', 'Entorno de desarrollo para .NET y C++.',           'SW00004', 0),
('SW00009', 'NetBeans Pro',            'Oracle',       '2011-04-20', 'Desarrollo',  199.00, 60, 'Procesador: 1 GHz',  'Java 6 o superior',    'IDE para Java, PHP y C/C++.',                     'SW00001', 0),
('SW00010', 'CorelDRAW X6',            'Corel',        '2012-03-15', 'Diseño',     4850.00, 12, 'Procesador: 1 GHz',  'Windows XP o superior','Ilustración vectorial y diseño gráfico.',         'SW00002', 0),
('SW00011', 'Windows 8 Pro',           'Microsoft',    '2012-10-26', 'Operativo',  3299.00, 30, 'Procesador: 1 GHz',  'N/D',                  'Sistema operativo con interfaz Metro.',           'SW00003', 0),
('SW00012', 'Mavericks Server',        'Apple',        '2013-10-22', 'Operativo',  1990.00, 10, 'Procesador: Intel',  'OS X 10.8',            'Servicios de red y archivos para Mac.',           'SW00004', 0),
('SW00013', 'Ingles Interactivo',      'EduSoft',      '2012-06-01', 'Educativo',   299.00, 50, 'Procesador: 500 MHz','Navegador web',        'Curso de inglés con ejercicios cortos.',   'SW00001', 0),
('SW00014', 'Mathematica 9',           'Wolfram',      '2012-11-28', 'Educativo',  9500.00,  3, 'Procesador: 1 GHz',  'Windows 7 o superior', 'Cálculo simbólico y numérico.',                   'SW00002', 0),
('SW00015', 'LibreOffice Pro',         'Document Foundation','2012-02-08','Ofimática',    89.90, 99, 'Procesador: 500 MHz','Windows XP o superior','Suite ofimática de código abierto.',              'SW00003', 0),
('SW00016', 'Office 2013 (preventa)',  'Microsoft',    '2027-06-01', 'Ofimática',  2599.00, 20, 'Procesador: 1 GHz',  'Windows 7 o superior', 'Producto aún no disponible a la venta.',          'SW00004', 0)
ON CONFLICT (clave) DO NOTHING;
SQL

echo "==> 4/4 docker-compose: cargar también los datos de demostración al crear el volumen"
python3 -I - <<'PY'
p = "docker-compose.yml"
try:
    s = open(p, encoding="utf-8").read()
except FileNotFoundError:
    print("   (no hay docker-compose.yml, se omite)")
    raise SystemExit(0)
line = "      - ./db/02-llenado.sql:/docker-entrypoint-initdb.d/02-llenado.sql:ro\n"
new = "      - ./db/03-demo-catalogo.sql:/docker-entrypoint-initdb.d/03-demo-catalogo.sql:ro\n"
if new in s:
    print("   ya estaba")
elif line in s:
    open(p, "w", encoding="utf-8").write(s.replace(line, line + new))
    print("   ok", p)
else:
    print("   AVISO: no encontré la línea de 02-llenado.sql en docker-compose.yml; agrega 03 a mano")
PY

git add -A
echo
echo "Listo. Compila con:  mvn -q clean package"
echo "Para ver la paginación, carga los datos de demostración en tu BD:"
echo "   psql -U postgres -d tiendasw -f db/03-demo-catalogo.sql"
