#!/usr/bin/env bash
# Fase 2, commit 1: Maven + Java 17 (todavía con javax), limpieza de APIs obsoletas, scripts de BD en UTF-8.
# Ejecutar desde la RAÍZ del repositorio (donde están proyectoUII/ y script/). No hace commit.
set -euo pipefail

[ -d proyectoUII/src/java ] || { echo "ERROR: no encuentro proyectoUII/src/java. Ejecuta el script desde la raíz del repo."; exit 1; }
[ -f script/creacion.sql ] && [ -f script/llenado.sql ] || { echo "ERROR: no encuentro script/creacion.sql y script/llenado.sql"; exit 1; }
if ! git diff --quiet || ! git diff --cached --quiet; then
  echo "ERROR: hay cambios sin commit. Haz commit o stash antes."; exit 1
fi

echo "==> 1/5 Estructura Maven (git mv conserva el historial)"
mkdir -p src/main db
git mv proyectoUII/src/java src/main/java
git mv proyectoUII/web src/main/webapp
git mv script/creacion.sql db/01-creacion.sql
git mv script/llenado.sql  db/02-llenado.sql

echo "==> 2/5 Quitar Ant/NetBeans y artefactos de build"
git rm -r -q --ignore-unmatch proyectoUII/nbproject proyectoUII/build.xml proyectoUII/build \
    proyectoUII/dist proyectoUII/src/conf proyectoUII/sesiones
rm -rf proyectoUII/nbproject proyectoUII/build proyectoUII/dist proyectoUII/sesiones proyectoUII/src/conf
rmdir proyectoUII/src proyectoUII script 2>/dev/null || true

echo "==> 3/5 pom.xml, docker-compose.yml y .gitignore"
cat > pom.xml <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0"
         xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="http://maven.apache.org/POM/4.0.0 http://maven.apache.org/xsd/maven-4.0.0.xsd">
    <modelVersion>4.0.0</modelVersion>

    <groupId>com.softwlearn</groupId>
    <artifactId>proyectoUII</artifactId>
    <version>1.0.0-SNAPSHOT</version>
    <packaging>war</packaging>
    <name>proyectoUII</name>
    <description>Tienda de software (JSF 2012) migrada a Java 17 y Jakarta EE</description>

    <properties>
        <maven.compiler.release>17</maven.compiler.release>
        <project.build.sourceEncoding>UTF-8</project.build.sourceEncoding>
        <failOnMissingWebXml>false</failOnMissingWebXml>
    </properties>

    <dependencies>
        <!-- Paso intermedio: API Java EE 8 (javax.*) para demostrar que el código original compila con Java 17.
             El commit 2 de la fase 2 la reemplaza por jakarta.jakartaee-web-api 10.0.0 -->
        <dependency>
            <groupId>javax</groupId>
            <artifactId>javaee-web-api</artifactId>
            <version>8.0.1</version>
            <scope>provided</scope>
        </dependency>
        <!-- Driver JDBC actual (el original usaba postgresql-9.1-901.jdbc4.jar, de 2012) -->
        <dependency>
            <groupId>org.postgresql</groupId>
            <artifactId>postgresql</artifactId>
            <version>42.7.4</version>
        </dependency>
    </dependencies>

    <build>
        <finalName>proyectoUII</finalName>
        <plugins>
            <plugin>
                <groupId>org.apache.maven.plugins</groupId>
                <artifactId>maven-compiler-plugin</artifactId>
                <version>3.13.0</version>
                <configuration>
                    <compilerArgs>
                        <arg>-Xlint:deprecation</arg>
                        <arg>-Xlint:removal</arg>
                    </compilerArgs>
                </configuration>
            </plugin>
            <plugin>
                <groupId>org.apache.maven.plugins</groupId>
                <artifactId>maven-war-plugin</artifactId>
                <version>3.4.0</version>
            </plugin>
        </plugins>
    </build>
</project>
XML

cat > docker-compose.yml <<'YML'
# PostgreSQL para desarrollo. Los scripts de db/ se ejecutan solo la primera vez que se crea el volumen.
services:
  db:
    image: postgres:16
    environment:
      POSTGRES_DB: tiendasw
      POSTGRES_USER: postgres
      POSTGRES_PASSWORD: postgres
    ports:
      - "5432:5432"
    volumes:
      - ./db/01-creacion.sql:/docker-entrypoint-initdb.d/01-creacion.sql:ro
      - ./db/02-llenado.sql:/docker-entrypoint-initdb.d/02-llenado.sql:ro
      - pgdata:/var/lib/postgresql/data
volumes:
  pgdata:
YML

touch .gitignore
for l in "target/" "*.class" "*.log" ".idea/" "*.iml" ".vscode/" "nbproject/private/" "*.war"; do
  grep -qxF "$l" .gitignore || echo "$l" >> .gitignore
done

echo "==> 4/5 Limpiar APIs obsoletas en AccesoDatos (sin cambiar la lógica)"
python3 -I - <<'PY'
import re, sys
p = "src/main/java/modelo/AccesoDatos.java"
s = open(p, encoding="utf-8").read()

def sub(old, new, count=1):
    global s
    n = s.count(old)
    if n != count:
        sys.exit(f"ERROR: esperaba {count} coincidencia(s) y hallé {n} para: {old!r}")
    s = s.replace(old, new)

sub('Class.forName ("org.postgresql.Driver").newInstance();', 'Class.forName("org.postgresql.Driver");')
sub('new Float(rset.getFloat(i))',   'Float.valueOf(rset.getFloat(i))')
sub('new Long(rset.getLong(i))',     'Long.valueOf(rset.getLong(i))')
sub('new Integer(rset.getInt(i))',   'Integer.valueOf(rset.getInt(i))')
sub('new Double(rset.getDouble(i))', 'Double.valueOf(rset.getDouble(i))')

# quitar finalize(): la conexión ya se cierra de forma explícita con desconectar()
pat = re.compile(r'\n    /\*\*\n     \* Código que se ejecuta cuando este objeto es colectado\.\n     \*/\n    @Override\n    public void finalize\(\) throws Exception\{\n        oConexion\.close\(\);\n        oConexion = null;\n    \}\n', re.M)
s, n = pat.subn("\n", s)
if n != 1:
    sys.exit("ERROR: no pude localizar el método finalize() para quitarlo")
open(p, "w", encoding="utf-8").write(s)
print("   AccesoDatos.java actualizado")
PY

echo "==> 5/5 Scripts de BD a UTF-8 y corrección de datos de prueba"
for f in db/01-creacion.sql db/02-llenado.sql; do
  if iconv -f UTF-8 -t UTF-8 "$f" >/dev/null 2>&1; then
    echo "   $f ya es UTF-8"
  else
    iconv -f ISO-8859-1 -t UTF-8 "$f" > "$f.tmp" && mv "$f.tmp" "$f"
    echo "   $f convertido de ISO-8859-1 a UTF-8"
  fi
done
sed -i "s/^CREATE DATABASE tiendasw ENCODING = 'LATIN1';/CREATE DATABASE tiendasw ENCODING = 'UTF8' TEMPLATE template0;  -- ejecutar como superusuario antes de este script/" db/01-creacion.sql
# el cliente de prueba debe llamarse igual que el usuario tipo 1 (llave foránea cliente.clave -> usuario.clave)
python3 -I - <<'PY'
import sys
p = "db/02-llenado.sql"
s = open(p, encoding="utf-8").read()
old = "VALUES ('opp', 'Oscar'"
if s.count(old) != 1:
    sys.exit("ERROR: no encontré el INSERT del cliente 'opp'")
open(p, "w", encoding="utf-8").write(s.replace(old, "VALUES ('opp026', 'Oscar'"))
PY
# el rol de BD es global al servidor: que el script no falle si ya existe (re-ejecutable)
python3 -I - <<'PY'
import sys
p = "db/01-creacion.sql"
s = open(p, encoding="utf-8").read()
old = "CREATE USER usrtiendasw WITH PASSWORD 'usrtiendasw';"
if s.count(old) != 1:
    sys.exit("ERROR: no encontré CREATE USER en 01-creacion.sql")
new = ("DO $$\nBEGIN\n  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'usrtiendasw') THEN\n"
       "    CREATE USER usrtiendasw WITH PASSWORD 'usrtiendasw';\n  END IF;\nEND\n$$;")
open(p, "w", encoding="utf-8").write(s.replace(old, new))
PY

git add -A
echo
echo "Listo. Revisa con:  git status  y  git diff --cached --stat"
