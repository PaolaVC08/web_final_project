#!/usr/bin/env bash
# Fase 2, commit 2: managed beans (@ManagedBean) -> CDI (@Named + ámbitos CDI). Sigue con javax.*, compila igual.
# Ejecutar desde la RAÍZ del repo, DESPUÉS del commit 1 (Maven). No hace commit.
set -euo pipefail

[ -f src/main/java/modelo/jbs/LoginJB.java ] || { echo "ERROR: falta src/main/java/modelo/jbs/LoginJB.java. ¿Aplicaste el commit 1 (Maven)?"; exit 1; }
grep -q "javax.faces.bean.ManagedBean" src/main/java/modelo/jbs/LoginJB.java || { echo "ERROR: LoginJB ya no usa @ManagedBean. ¿Ya aplicaste este commit?"; exit 1; }
if ! git diff --quiet || ! git diff --cached --quiet; then
  echo "ERROR: hay cambios sin commit. Haz commit del paso anterior primero."; exit 1
fi

python3 -I - <<'PY'
import sys, re

pending = {}

def load(p):
    if p in pending:
        return pending[p]
    raw = open(p, "rb").read().decode("utf-8", errors="surrogateescape")
    return raw.replace("\r\n", "\n"), "\r\n" in raw

def save(p, s, crlf):
    pending[p] = (s, crlf)

def flush():
    for p, (s, crlf) in pending.items():
        if crlf:
            s = s.replace("\n", "\r\n")
        open(p, "wb").write(s.encode("utf-8", errors="surrogateescape"))
        print("   ok", p)

def edit(p, pairs, regex=()):
    s, crlf = load(p)
    for old, new in pairs:
        n = s.count(old)
        if n != 1:
            sys.exit(f"ERROR en {p}: esperaba 1 coincidencia y hallé {n} para:\n{old}\n(No se modificó ningún archivo.)")
        s = s.replace(old, new)
    for pat, new in regex:
        s, n = re.subn(pat, new, s, flags=re.M)
        if n != 1:
            sys.exit(f"ERROR en {p}: patrón {pat!r} coincidió {n} veces, esperaba 1. (No se modificó ningún archivo.)")
    save(p, s, crlf)

J = "src/main/java/modelo/"

# --- Beans: @ManagedBean(name=..) -> @Named(..) + ámbitos CDI --------------------------------
edit(J + "jbs/Identificado.java", [
    ("import javax.faces.bean.ManagedBean;\nimport javax.faces.bean.SessionScoped;",
     "import javax.enterprise.context.SessionScoped;\nimport javax.inject.Named;"),
    ('@ManagedBean(name="oIdentificado")\n@SessionScoped', '@Named("oIdentificado")\n@SessionScoped'),
])
edit(J + "jbs/ConsultaArticulos.java", [
    ("import javax.faces.bean.ManagedBean;\nimport javax.faces.bean.RequestScoped;",
     "import javax.enterprise.context.RequestScoped;\nimport javax.inject.Named;"),
    ('@ManagedBean(name="oConsArticulos")\n@RequestScoped', '@Named("oConsArticulos")\n@RequestScoped'),
])
edit(J + "jbs/EdicionArticulo.java", [
    ("import javax.faces.bean.ManagedBean;\nimport javax.faces.bean.SessionScoped;",
     "import javax.enterprise.context.SessionScoped;\nimport javax.inject.Named;"),
    ('@ManagedBean(name="oEdicion")\n@SessionScoped', '@Named("oEdicion")\n@SessionScoped'),
])

# --- LoginJB: el bean de sesión se INYECTA; ya no se guarda a mano en la HttpSession ---------
s, crlf = load(J + "jbs/LoginJB.java")
pat = (r"^([ \t]*)oIdentificado = new Identificado\(\);\n[ \t]*oIdentificado\.setUsuario\(oUsu\);\n"
       r"[ \t]*HttpSession session = \(HttpSession\)facesContext\.getExternalContext\(\)\.getSession\(false\);\n"
       r"[ \t]*session\.setAttribute\(\"oIdentificado\", oIdentificado\);\n")
s, n = re.subn(pat, r"\1oIdentificado.setUsuario(oUsu);\n", s, flags=re.M)
if n != 2:
    sys.exit(f"ERROR en LoginJB: esperaba 2 bloques 'new Identificado()' y hallé {n}. (No se modificó ningún archivo.)")
pairs = [
    ("import javax.faces.bean.ManagedBean;\nimport javax.faces.bean.RequestScoped;",
     "import javax.enterprise.context.RequestScoped;\nimport javax.inject.Inject;\nimport javax.inject.Named;"),
    ('@ManagedBean(name="oLogin")\n@RequestScoped', '@Named("oLogin")\n@RequestScoped'),
    ("    private String cve;\n    private String pwd;\n",
     "    private String cve;\n    private String pwd;\n\n"
     "    // Bean de sesión gestionado por CDI. Con @ManagedBean bastaba guardarlo en la HttpSession\n"
     "    // por nombre; con CDI hay que inyectarlo, si no la vista leería otra instancia vacía.\n"
     "    @Inject\n    private Identificado oIdentificado;\n"),
    ('        String sRet = "index";\n        Identificado oIdentificado;\n', '        String sRet = "index";\n'),
    ("        FacesContext facesContext = FacesContext.getCurrentInstance();\n        Usuario oUsu = new Cliente();",
     "        Usuario oUsu = new Cliente();"),
]
for old, new in pairs:
    if s.count(old) != 1:
        sys.exit(f"ERROR en LoginJB: esperaba 1 coincidencia para:\n{old}")
    s = s.replace(old, new)
save(J + "jbs/LoginJB.java", s, crlf)

# --- FiltroAcceso: lee Identificado desde CDI (sigue SIN registrarse, igual que el original) --
edit(J + "filtro/FiltroAcceso.java", [
    ("import javax.servlet.http.*;\n\nimport modelo.jbs.Identificado;",
     "import javax.servlet.http.*;\nimport javax.inject.Inject;\n\nimport modelo.jbs.Identificado;"),
    ("\tServletContext servletContext = null;\n",
     "\tServletContext servletContext = null;\n\n\t@Inject\n\tprivate Identificado oIdentificado;\n"),
    ("\t\tHttpServletRequest httpRequest = (HttpServletRequest)request;\n", ""),
    ("\t\tHttpSession session = httpRequest.getSession();\n\t\tIdentificado oFirm;\n", ""),
    ("\t\toFirm = (Identificado)session.getAttribute(\"oIdentificado\");\n\t\tif (oFirm == null){",
     "\t\tif (oIdentificado == null || !oIdentificado.isIdentificado()){"),
])

# --- Modelo: serializable (ámbito de sesión) y sin la conexión JDBC dentro del estado ---------
for cls in ("Usuario", "Articulo"):
    edit(J + cls + ".java", [
        (f"public class {cls} {{\n",
         f"public class {cls} implements java.io.Serializable {{\n    private static final long serialVersionUID = 1L;\n"),
    ])
for cls in ("Usuario", "Cliente", "Articulo"):
    edit(J + cls + ".java", [], regex=[(r"^([ \t]*)AccesoDatos oAD = null;", r"\1transient AccesoDatos oAD = null;")])

flush()
PY

echo "==> beans.xml (CDI 2.0): sin él, CDI no descubre los @Named"
cat > src/main/webapp/WEB-INF/beans.xml <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<beans xmlns="http://xmlns.jcp.org/xml/ns/javaee"
       xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
       xsi:schemaLocation="http://xmlns.jcp.org/xml/ns/javaee http://xmlns.jcp.org/xml/ns/javaee/beans_2_0.xsd"
       version="2.0" bean-discovery-mode="annotated">
</beans>
XML

if grep -rn "javax.faces.bean" src/main; then echo "ERROR: quedan usos de javax.faces.bean"; exit 1; fi
git add -A
echo
echo "Listo. Compila con:  mvn -q clean package   y luego  git diff --cached --stat"
