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
