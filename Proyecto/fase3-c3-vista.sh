#!/usr/bin/env bash
# Fase 3, commit 3: formulario de filtros y paginador en consultarCatalogo.xhtml.
# Ejecutar desde la RAÍZ del repo, DESPUÉS del commit 2 de la Fase 3. No hace commit.
set -euo pipefail

F=src/main/webapp/consultarCatalogo.xhtml
[ -f "$F" ] || { echo "ERROR: no encuentro $F (¿raíz del repo?)"; exit 1; }
grep -q "ViewScoped" src/main/java/modelo/jbs/ConsultaArticulos.java || { echo "ERROR: falta el commit 2 de la Fase 3 (fase3-c2-bean.sh)"; exit 1; }
grep -q 'id="filtros"' "$F" && { echo "ERROR: este commit ya está aplicado"; exit 1; }
if ! git diff --quiet || ! git diff --cached --quiet; then
  echo "ERROR: hay cambios sin commit. Haz commit del paso anterior primero."; exit 1
fi

python3 -I - <<'PY'
import re, sys

p = "src/main/webapp/consultarCatalogo.xhtml"
raw = open(p, "rb").read().decode("utf-8", errors="surrogateescape")
crlf = "\r\n" in raw
s = raw.replace("\r\n", "\n")

filtros = '''<h:form id="filtros">
                    <h:panelGrid columns="4" cellpadding="3">
                        <h:outputLabel for="fNombre" value="Nombre"/>
                        <h:inputText id="fNombre" styleClass="fondo2" value="#{oConsArticulos.filtro.nombre}"/>
                        <h:outputLabel for="fMarca" value="Marca"/>
                        <h:inputText id="fMarca" styleClass="fondo2" value="#{oConsArticulos.filtro.marca}"/>
                        <h:outputLabel for="fTipo" value="Tipo"/>
                        <h:selectOneMenu id="fTipo" styleClass="fondo2" value="#{oConsArticulos.filtro.tipo}">
                            <f:selectItem itemLabel="Todos" itemValue="" noSelectionOption="true"/>
                            <f:selectItems value="#{oConsArticulos.tipos}"/>
                        </h:selectOneMenu>
                        <h:outputLabel for="fPorPagina" value="Por p&aacute;gina"/>
                        <h:selectOneMenu id="fPorPagina" styleClass="fondo2" value="#{oConsArticulos.tamanio}">
                            <f:selectItem itemLabel="5" itemValue="5"/>
                            <f:selectItem itemLabel="10" itemValue="10"/>
                            <f:selectItem itemLabel="20" itemValue="20"/>
                        </h:selectOneMenu>
                        <h:outputLabel for="fPrecioMin" value="Precio m&iacute;nimo"/>
                        <h:inputText id="fPrecioMin" styleClass="fondo2" value="#{oConsArticulos.filtro.precioMin}">
                            <f:validateDoubleRange minimum="0"/>
                        </h:inputText>
                        <h:outputLabel for="fPrecioMax" value="Precio m&aacute;ximo"/>
                        <h:inputText id="fPrecioMax" styleClass="fondo2" value="#{oConsArticulos.filtro.precioMax}">
                            <f:validateDoubleRange minimum="0"/>
                        </h:inputText>
                    </h:panelGrid>
                    <h:messages style="color:red" globalOnly="false"/>
                    <h:commandButton styleClass="submit2" value="Buscar" action="#{oConsArticulos.buscar}"/>
                    <h:commandButton styleClass="submit2" value="Limpiar" action="#{oConsArticulos.limpiar}" immediate="true"/>
                </h:form>
                <div style="height:8px"></div>
                <h:form id="articulos">'''

paginador = '''</h:form>
                <h:form id="paginador">
                    <h:panelGroup rendered="#{!oConsArticulos.pagina.vacia}">
                        <h:commandButton styleClass="submit2" value="&laquo; Anterior" action="#{oConsArticulos.anterior}"
                                         disabled="#{!oConsArticulos.pagina.hayAnterior}"/>
                        <h:outputText value=" P&aacute;gina #{oConsArticulos.pagina.numero} de #{oConsArticulos.pagina.totalPaginas} &middot; Art&iacute;culos #{oConsArticulos.pagina.desde} a #{oConsArticulos.pagina.hasta} de #{oConsArticulos.pagina.total} "/>
                        <h:commandButton styleClass="submit2" value="Siguiente &raquo;" action="#{oConsArticulos.siguiente}"
                                         disabled="#{!oConsArticulos.pagina.haySiguiente}"/>
                    </h:panelGroup>
                    <h:outputText style="color:red" value="No se encontraron art&iacute;culos con esos filtros."
                                  rendered="#{oConsArticulos.pagina.vacia}"/>
                </h:form>'''

s, n1 = re.subn(r'<h:form id="articulos">', lambda m: filtros, s)
if n1 != 1:
    sys.exit(f"ERROR: esperaba 1 formulario 'articulos' y hallé {n1}. (No se modificó nada.)")
s, n2 = re.subn(r'</h:form>(\n[ \t]*<div style="height:10px"></div>)', lambda m: paginador + m.group(1), s)
if n2 != 1:
    sys.exit(f"ERROR: no encontré el cierre del formulario 'articulos' antes del div de 10px. (No se modificó nada.)")

if crlf:
    s = s.replace("\n", "\r\n")
open(p, "wb").write(s.encode("utf-8", errors="surrogateescape"))
print("   ok", p)

import xml.dom.minidom as m
# Las entidades (&aacute;...) las resuelve el DOCTYPE en Faces; para validar la estructura las neutralizamos.
chk = re.sub(r"&(?!amp;|lt;|gt;|quot;|apos;)[a-zA-Z]+;", "X", s)
chk = re.sub(r"<!DOCTYPE[^>]*>", "", chk)
try:
    m.parseString(chk.encode("utf-8", errors="replace"))
    print("   estructura XML correcta")
except Exception as e:
    sys.exit(f"ERROR: el XHTML resultante no está bien formado: {e}")
PY

git add -A
echo "Listo. Compila con:  mvn -q clean package   y prueba el catálogo en GlassFish."
