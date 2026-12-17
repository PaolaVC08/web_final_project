#!/usr/bin/env bash
# Fase 2, commit 3: javax.* -> jakarta.* (Java, pom, descriptores y plantillas XHTML) para Jakarta EE 10 / GlassFish 7.
# Ejecutar desde la RAÍZ del repo, DESPUÉS del commit 2 (CDI). No hace commit.
# Si algo falla a medias: git reset --hard && git clean -fd   (vuelve al commit anterior)
set -euo pipefail

grep -q "javax.inject.Named" src/main/java/modelo/jbs/LoginJB.java 2>/dev/null || { echo "ERROR: LoginJB no usa @Named con javax. ¿Aplicaste el commit 2 (CDI) y no este?"; exit 1; }
grep -q "<artifactId>javaee-web-api</artifactId>" pom.xml || { echo "ERROR: pom.xml no tiene javaee-web-api. ¿Ya aplicaste este commit?"; exit 1; }
if ! git diff --quiet || ! git diff --cached --quiet; then
  echo "ERROR: hay cambios sin commit. Haz commit del paso anterior primero."; exit 1
fi

echo "==> 1/6 pom.xml: Java EE 8 (javax) -> Jakarta EE 10 Web API"
python3 -I - <<'PY'
import re, sys
p = "pom.xml"
s = open(p, encoding="utf-8").read()
pat = re.compile(r"[ \t]*<!-- Paso intermedio.*?</dependency>\n", re.S)
new = """        <!-- Jakarta EE 10 Web Profile (Faces 4.0, CDI 4.0, Servlet 6.0). GlassFish 7 ya la incluye: alcance provided -->
        <dependency>
            <groupId>jakarta.platform</groupId>
            <artifactId>jakarta.jakartaee-web-api</artifactId>
            <version>10.0.0</version>
            <scope>provided</scope>
        </dependency>
"""
s, n = pat.subn(new, s)
if n != 1:
    sys.exit("ERROR: no pude localizar el bloque javaee-web-api en pom.xml")
open(p, "w", encoding="utf-8").write(s)
PY

echo "==> 2/6 Java: javax.faces/servlet/inject/enterprise -> jakarta.*"
python3 -I - <<'PY'
import re, pathlib, sys
pat = re.compile(r"\bjavax\.(faces|servlet|inject|enterprise)\b")
n = 0
for f in pathlib.Path("src/main/java").rglob("*.java"):
    raw = f.read_bytes().decode("utf-8", errors="surrogateescape")
    new, k = pat.subn(r"jakarta.\1", raw)
    if k:
        f.write_bytes(new.encode("utf-8", errors="surrogateescape"))
        n += k
left = [str(f) for f in pathlib.Path("src/main/java").rglob("*.java")
        if "javax." in f.read_bytes().decode("utf-8", errors="surrogateescape")]
if left:
    sys.exit("ERROR: quedan referencias javax.* en: " + ", ".join(left))
print(f"   {n} referencias renombradas")
PY

echo "==> 3/6 Descriptores: web.xml 6.0, beans.xml 4.0, faces-config.xml 4.0, glassfish-web.xml"
cat > src/main/webapp/WEB-INF/web.xml <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<web-app xmlns="https://jakarta.ee/xml/ns/jakartaee"
         xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="https://jakarta.ee/xml/ns/jakartaee https://jakarta.ee/xml/ns/jakartaee/web-app_6_0.xsd"
         version="6.0">
    <context-param>
        <param-name>jakarta.faces.PROJECT_STAGE</param-name>
        <param-value>Development</param-value>
    </context-param>
    <servlet>
        <servlet-name>Faces Servlet</servlet-name>
        <servlet-class>jakarta.faces.webapp.FacesServlet</servlet-class>
        <load-on-startup>1</load-on-startup>
    </servlet>
    <servlet-mapping>
        <servlet-name>Faces Servlet</servlet-name>
        <url-pattern>/faces/*</url-pattern>
    </servlet-mapping>
    <session-config>
        <session-timeout>
            30
        </session-timeout>
    </session-config>
    <welcome-file-list>
        <welcome-file>faces/index.xhtml</welcome-file>
    </welcome-file-list>
</web-app>
XML
cat > src/main/webapp/WEB-INF/beans.xml <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<beans xmlns="https://jakarta.ee/xml/ns/jakartaee"
       xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
       xsi:schemaLocation="https://jakarta.ee/xml/ns/jakartaee https://jakarta.ee/xml/ns/jakartaee/beans_4_0.xsd"
       version="4.0" bean-discovery-mode="annotated">
</beans>
XML
cat > src/main/webapp/WEB-INF/faces-config.xml <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<faces-config xmlns="https://jakarta.ee/xml/ns/jakartaee"
              xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
              xsi:schemaLocation="https://jakarta.ee/xml/ns/jakartaee https://jakarta.ee/xml/ns/jakartaee/web-facesconfig_4_0.xsd"
              version="4.0">
</faces-config>
XML
cat > src/main/webapp/WEB-INF/glassfish-web.xml <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE glassfish-web-app PUBLIC "-//GlassFish.org//DTD GlassFish Application Server 3.1 Servlet 3.0//EN" "http://glassfish.org/dtds/glassfish-web-app_3_0-1.dtd">
<glassfish-web-app error-url="">
    <context-root>/proyectoUII</context-root>
</glassfish-web-app>
XML
git rm -q --ignore-unmatch src/main/webapp/META-INF/context.xml   # descriptor propio de Tomcat

echo "==> 4/6 Eliminar los 3 XHTML duplicados o sin uso"
git rm -q --ignore-unmatch src/main/webapp/consultarCatalogo_1.xhtml \
                           src/main/webapp/consultarCatalogo_2.xhtml \
                           src/main/webapp/WEB-INF/facelets/templates/login.xhtml

echo "==> 5/6 XHTML: namespaces java.sun.com -> jakarta.*"
python3 -I - <<'PY'
import pathlib, sys
m = {'"http://java.sun.com/jsf/html"': '"jakarta.faces.html"',
     '"http://java.sun.com/jsf/core"': '"jakarta.faces.core"',
     '"http://java.sun.com/jsf/facelets"': '"jakarta.faces.facelets"',
     '"http://java.sun.com/jsp/jstl/core"': '"jakarta.tags.core"'}
n = 0
for f in pathlib.Path("src/main/webapp").rglob("*.xhtml"):
    raw = f.read_bytes().decode("utf-8", errors="surrogateescape")
    new = raw
    for old, rep in m.items():
        n += new.count(old)
        new = new.replace(old, rep)
    if new != raw:
        f.write_bytes(new.encode("utf-8", errors="surrogateescape"))
left = [str(f) for f in pathlib.Path("src/main/webapp").rglob("*")
        if f.is_file() and f.suffix in (".xhtml", ".xml")
        and "java.sun.com" in f.read_bytes().decode("utf-8", errors="surrogateescape")]
if left:
    sys.exit("ERROR: quedan namespaces java.sun.com en: " + ", ".join(left))
print(f"   {n} namespaces actualizados")
PY

echo "==> 6/6 Comprobación de que los XML son válidos"
python3 -I - <<'PY'
import xml.dom.minidom as m, sys
for f in ("pom.xml", "src/main/webapp/WEB-INF/web.xml", "src/main/webapp/WEB-INF/beans.xml",
          "src/main/webapp/WEB-INF/faces-config.xml"):
    try:
        m.parse(f)
    except Exception as e:
        sys.exit(f"ERROR: {f} no es XML válido: {e}")
print("   XML bien formados")
PY

git add -A
echo
echo "Listo. Compila con:  mvn -q clean package   y luego  git diff --cached --stat"
