

-- ----------------------------------------------------------------------------
-- 1. TABLA: CLIENTE (6 campos propios + 1 PK)
-- ----------------------------------------------------------------------------
CREATE TABLE dbo.CLIENTE (
    id_cliente INT IDENTITY(1,1) PRIMARY KEY,
    razon_social VARCHAR(120) NOT NULL,
    ruc CHAR(11) NOT NULL UNIQUE,
    direccion VARCHAR(150) NOT NULL,
    telefono VARCHAR(15) NULL,
    correo VARCHAR(100) NULL,
    estado VARCHAR(10) NOT NULL CONSTRAINT df_cliente_estado DEFAULT 'ACTIVO',
    CONSTRAINT chk_cliente_ruc CHECK (LEN(ruc) = 11 AND ruc NOT LIKE '%[^0-9]%'),
    CONSTRAINT chk_cliente_estado CHECK (estado IN ('ACTIVO', 'INACTIVO'))
);
GO

-- ----------------------------------------------------------------------------
-- 2. TABLA: CHOFER (7 campos propios + 1 PK)
-- ----------------------------------------------------------------------------
CREATE TABLE dbo.CHOFER (
    id_chofer INT IDENTITY(1,1) PRIMARY KEY,
    nombres VARCHAR(60) NOT NULL,
    apellidos VARCHAR(60) NOT NULL,
    dni CHAR(8) NOT NULL UNIQUE,
    nro_licencia VARCHAR(12) NOT NULL UNIQUE,
    categoria_licencia VARCHAR(6) NOT NULL,
    fecha_venc_licencia DATE NOT NULL,
    estado VARCHAR(12) NOT NULL CONSTRAINT df_chofer_estado DEFAULT 'ACTIVO',
    CONSTRAINT chk_chofer_dni CHECK (LEN(dni) = 8 AND dni NOT LIKE '%[^0-9]%'),
    CONSTRAINT chk_chofer_cat CHECK (categoria_licencia IN ('A-IIIb', 'A-IIIc')),
    CONSTRAINT chk_chofer_estado CHECK (estado IN ('ACTIVO', 'INACTIVO', 'SUSPENDIDO'))
);
GO

-- ----------------------------------------------------------------------------
-- 3. TABLA: TRACTOCAMION (6 campos propios + 1 PK)
-- ----------------------------------------------------------------------------
CREATE TABLE dbo.TRACTOCAMION (
    id_tractocamion INT IDENTITY(1,1) PRIMARY KEY,
    placa VARCHAR(10) NOT NULL UNIQUE,
    marca VARCHAR(40) NOT NULL,
    modelo VARCHAR(40) NOT NULL,
    anio SMALLINT NULL,
    caracteristicas VARCHAR(200) NULL,
    estado VARCHAR(15) NOT NULL CONSTRAINT df_tracto_estado DEFAULT 'DISPONIBLE',
    CONSTRAINT chk_tracto_anio CHECK (anio IS NULL OR (anio BETWEEN 1995 AND 2030)),
    CONSTRAINT chk_tracto_estado CHECK (estado IN ('DISPONIBLE', 'EN_SERVICIO', 'MANTENIMIENTO', 'BAJA'))
);
GO

-- ----------------------------------------------------------------------------
-- 4. TABLA: SEMIRREMOLQUE (7 campos propios + 1 PK)
-- ----------------------------------------------------------------------------
CREATE TABLE dbo.SEMIRREMOLQUE (
    id_semirremolque INT IDENTITY(1,1) PRIMARY KEY,
    placa VARCHAR(10) NOT NULL UNIQUE,
    marca VARCHAR(40) NULL,
    modelo VARCHAR(40) NULL,
    tipo VARCHAR(40) NOT NULL,
    propiedad VARCHAR(10) NOT NULL,
    proveedor VARCHAR(100) NULL,
    estado VARCHAR(15) NOT NULL CONSTRAINT df_semi_estado DEFAULT 'DISPONIBLE',
    CONSTRAINT chk_semi_propiedad CHECK (propiedad IN ('PROPIO', 'ALQUILADO')),
    CONSTRAINT chk_semi_proveedor CHECK (
        (propiedad = 'PROPIO' AND proveedor IS NULL) OR
        (propiedad = 'ALQUILADO' AND proveedor IS NOT NULL)
    ),
    CONSTRAINT chk_semi_estado CHECK (estado IN ('DISPONIBLE', 'EN_SERVICIO', 'MANTENIMIENTO', 'BAJA'))
);
GO

-- ----------------------------------------------------------------------------
-- 5. TABLA: UBIGEO (Catálogo oficial INEI)
-- ----------------------------------------------------------------------------
CREATE TABLE dbo.UBIGEO (
    id_ubigeo CHAR(6) PRIMARY KEY,
    departamento VARCHAR(60) NOT NULL,
    provincia VARCHAR(60) NOT NULL,
    distrito VARCHAR(60) NOT NULL,
    catalogo_oficial VARCHAR(40) NOT NULL CONSTRAINT df_ubigeo_cat DEFAULT 'INEI_PERU',
    CONSTRAINT chk_ubigeo_cod CHECK (LEN(id_ubigeo) = 6 AND id_ubigeo NOT LIKE '%[^0-9]%')
);

-- ----------------------------------------------------------------------------
-- 6. TABLA: ACOPLAMIENTO (Vinculación histórica Tractocamión - Semirremolque)
-- ----------------------------------------------------------------------------
CREATE TABLE dbo.ACOPLAMIENTO (
    id_acoplamiento INT IDENTITY(1,1) PRIMARY KEY,
    id_tractocamion INT NOT NULL,
    id_semirremolque INT NOT NULL,
    fecha_inicio DATE NOT NULL,
    fecha_fin DATE NULL,
    CONSTRAINT fk_acop_tracto FOREIGN KEY (id_tractocamion) REFERENCES dbo.TRACTOCAMION(id_tractocamion),
    CONSTRAINT fk_acop_semi FOREIGN KEY (id_semirremolque) REFERENCES dbo.SEMIRREMOLQUE(id_semirremolque),
    CONSTRAINT chk_acop_fechas CHECK (fecha_fin IS NULL OR fecha_fin >= fecha_inicio)
);

-- ----------------------------------------------------------------------------
-- 7. TABLA: FLETE (7 campos propios + 1 PK + 1 FK)
-- ----------------------------------------------------------------------------
CREATE TABLE dbo.FLETE (
    id_flete INT IDENTITY(1,1) PRIMARY KEY,
    id_cliente INT NOT NULL,
    distancia_km DECIMAL(7,1) NOT NULL,
    fecha_salida DATE NOT NULL,
    fecha_llegada DATE NULL,
    descripcion_carga VARCHAR(150) NOT NULL,
    peso_tn DECIMAL(6,2) NOT NULL,
    monto_flete DECIMAL(10,2) NOT NULL,
    estado VARCHAR(10) NOT NULL CONSTRAINT df_flete_estado DEFAULT 'PROGRAMADO',
    CONSTRAINT fk_flete_cliente FOREIGN KEY (id_cliente) REFERENCES dbo.CLIENTE(id_cliente),
    CONSTRAINT chk_flete_dist CHECK (distancia_km > 0),
    CONSTRAINT chk_flete_fechas CHECK (fecha_llegada IS NULL OR fecha_llegada >= fecha_salida),
    CONSTRAINT chk_flete_peso CHECK (peso_tn > 0),
    CONSTRAINT chk_flete_monto CHECK (monto_flete > 0),
    CONSTRAINT chk_flete_estado CHECK (estado IN ('PROGRAMADO', 'EN_RUTA', 'ENTREGADO', 'LIQUIDADO', 'ANULADO'))
);
GO

-- ----------------------------------------------------------------------------
-- 8. TABLA: GUIA_TRANSPORTISTA (8 campos propios + 1 PK + 5 FKs)
-- ----------------------------------------------------------------------------
CREATE TABLE dbo.GUIA_TRANSPORTISTA (
    id_guia INT IDENTITY(1,1) PRIMARY KEY,
    id_flete INT NOT NULL UNIQUE,
    id_chofer INT NOT NULL,
    id_acoplamiento INT NOT NULL,
    serie CHAR(4) NOT NULL,
    numero INT NOT NULL,
    fecha_emision DATE NOT NULL,
    id_ubigeo_partida CHAR(6) NOT NULL,
    direccion_partida VARCHAR(150) NOT NULL,
    id_ubigeo_llegada CHAR(6) NOT NULL,
    direccion_llegada VARCHAR(150) NOT NULL,
    motivo_traslado VARCHAR(60) NOT NULL,
    estado VARCHAR(10) NOT NULL CONSTRAINT df_guia_estado DEFAULT 'EMITIDA',
    CONSTRAINT fk_guia_flete FOREIGN KEY (id_flete) REFERENCES dbo.FLETE(id_flete),
    CONSTRAINT fk_guia_chofer FOREIGN KEY (id_chofer) REFERENCES dbo.CHOFER(id_chofer),
    CONSTRAINT fk_guia_acop FOREIGN KEY (id_acoplamiento) REFERENCES dbo.ACOPLAMIENTO(id_acoplamiento),
    CONSTRAINT fk_guia_ubigeo_part FOREIGN KEY (id_ubigeo_partida) REFERENCES dbo.UBIGEO(id_ubigeo),
    CONSTRAINT fk_guia_ubigeo_lleg FOREIGN KEY (id_ubigeo_llegada) REFERENCES dbo.UBIGEO(id_ubigeo),
    CONSTRAINT chk_guia_num CHECK (numero > 0),
    CONSTRAINT chk_guia_estado CHECK (estado IN ('EMITIDA', 'ANULADA')),
    CONSTRAINT uq_guia_serie_num UNIQUE (serie, numero)
);
GO

-- ----------------------------------------------------------------------------
-- 9. TABLA: MOVIMIENTO_VIATICO (6 campos propios + 1 PK + 1 FK)
-- ----------------------------------------------------------------------------
CREATE TABLE dbo.MOVIMIENTO_VIATICO (
    id_movimiento INT IDENTITY(1,1) PRIMARY KEY,
    id_flete INT NOT NULL,
    tipo VARCHAR(15) NOT NULL,
    monto DECIMAL(10,2) NOT NULL,
    fecha DATE NOT NULL,
    lugar VARCHAR(80) NULL,
    comprobante VARCHAR(30) NULL,
    observacion VARCHAR(150) NULL,
    CONSTRAINT fk_viatico_flete FOREIGN KEY (id_flete) REFERENCES dbo.FLETE(id_flete),
    CONSTRAINT chk_viatico_tipo CHECK (tipo IN ('ADELANTO', 'PEAJE', 'COMBUSTIBLE', 'OTRO')),
    CONSTRAINT chk_viatico_monto CHECK (monto > 0)
);
GO

-- 02. DML - A. Inserción de datos (9 sentencias INSERT con múltiples campos)
-- Requiere haber ejecutado 01_crear_base_y_tablas.sql.

USE DB_Transporte_Rilakkuma;
GO

-- 1. Inserción múltiple en UBIGEO (Sur del Perú: Arequipa, Moquegua, Tacna)
INSERT INTO dbo.UBIGEO (id_ubigeo, departamento, provincia, distrito, catalogo_oficial) VALUES
('040102', 'AREQUIPA', 'AREQUIPA', 'ALTO SELVA ALEGRE', 'INEI_PERU'),
('040104', 'AREQUIPA', 'AREQUIPA', 'CERRO COLORADO', 'INEI_PERU'),
('040701', 'AREQUIPA', 'ISLAY', 'MOLLENDO', 'INEI_PERU'),
('180101', 'MOQUEGUA', 'MARISCAL NIETO', 'MOQUEGUA', 'INEI_PERU'),
('180301', 'MOQUEGUA', 'ILO', 'ILO', 'INEI_PERU'),
('230101', 'TACNA', 'TACNA', 'TACNA', 'INEI_PERU');

-- 2. Inserción múltiple en CLIENTE
INSERT INTO dbo.CLIENTE (razon_social, ruc, direccion, telefono, correo, estado) VALUES
('CORPORACION ACEROS AREQUIPA S.A.', '20370146994', 'Av. Enrique Meiggs 297, Parque Industrial, Arequipa', '054-381200', 'logistica@acerosarequipa.com', 'ACTIVO'),
('DISTRIBUIDORA SUR PERU S.A.C.', '20601458921', 'Parque Industrial Río Seco Mz. C Lt. 12, Cerro Colorado', '959842110', 'despachos@distsurperu.pe', 'ACTIVO'),
('AGROINDUSTRIAS DEL VALLE TACNA E.I.R.L.', '20532987410', 'Av. Industrial 1420, Pocollay, Tacna', '952410338', 'operaciones@agrovalletacna.com', 'ACTIVO'),
('CONSTRUCTORA ALTIPLANO S.R.L.', '20455812093', 'Calle Los Alamos 310, Moquegua', '953774120', 'compras@constaltiplano.pe', 'ACTIVO');

-- 3. Inserción múltiple en CHOFER
INSERT INTO dbo.CHOFER (nombres, apellidos, dni, nro_licencia, categoria_licencia, fecha_venc_licencia, estado) VALUES
('Carlos Alberto', 'Mamani Quispe', '41859632', 'H41859632', 'A-IIIc', '2028-06-15', 'ACTIVO'),
('Jorge Luis', 'Condori Huanca', '43920184', 'H43920184', 'A-IIIc', '2027-11-20', 'ACTIVO'),
('Miguel Angel', 'Paredes Ticona', '45102938', 'H45102938', 'A-IIIb', '2027-03-10', 'ACTIVO'),
('Roberto', 'Choquehuanca Apaza', '40771234', 'H40771234', 'A-IIIc', '2026-12-30', 'INACTIVO');

-- 4. Inserción múltiple en TRACTOCAMION (Flota propia de 2 tractocamiones)
INSERT INTO dbo.TRACTOCAMION (placa, marca, modelo, anio, caracteristicas, estado) VALUES
('V8K-912', 'VOLVO', 'FH 540', 2021, 'Tracción 6x4, motor 540 HP, freno retardador hidráulico', 'DISPONIBLE'),
('V9M-845', 'SCANIA', 'R500 A6x4', 2022, 'Tracción 6x4, suspensión neumática, litera doble', 'DISPONIBLE');

-- 5. Inserción múltiple en SEMIRREMOLQUE
INSERT INTO dbo.SEMIRREMOLQUE (placa, marca, modelo, tipo, propiedad, proveedor, estado) VALUES
('V1A-981', 'RANDON', 'SR CA 03', 'Plataforma 3 ejes', 'PROPIO', NULL, 'DISPONIBLE'),
('V2B-974', 'FACCHINI', 'Furgón Seco 3E', 'Furgón cerrado', 'PROPIO', NULL, 'DISPONIBLE'),
('C4T-990', 'LIBRELATO', 'Tolva Granelera', 'Tolva encapsulada', 'ALQUILADO', 'ALQUILERES DEL SUR S.A.C.', 'DISPONIBLE'),
('B8P-965', 'GUERRA', 'Cama Baja 3E', 'Cama baja maquinaria', 'ALQUILADO', 'MAQUINARIAS Y REMOLQUES MISTI E.I.R.L.', 'BAJA');

-- 6. Inserción múltiple en ACOPLAMIENTO (2 vigentes y 1 histórico ya finalizado, sin superposición)
INSERT INTO dbo.ACOPLAMIENTO (id_tractocamion, id_semirremolque, fecha_inicio, fecha_fin) VALUES
(1, 1, '2026-10-01', NULL),
(2, 2, '2026-10-05', NULL),
(1, 3, '2026-09-01', '2026-09-30');

-- 7. Inserción múltiple en FLETE (estados según el diccionario: PROGRAMADO, EN_RUTA, ENTREGADO, LIQUIDADO, ANULADO)
INSERT INTO dbo.FLETE (id_cliente, distancia_km, fecha_salida, fecha_llegada, descripcion_carga, peso_tn, monto_flete, estado) VALUES
(1, 415.5, '2026-11-02', '2026-11-03', 'Varillas de acero corrugado 1/2 pulgada', 28.50, 4800.00, 'LIQUIDADO'),
(2, 225.0, '2026-11-08', '2026-11-08', 'Abarrotes y bebidas embotelladas paletizadas', 22.00, 2950.00, 'LIQUIDADO'),
(3, 420.0, '2026-11-15', '2026-11-16', 'Insumos agrícolas y fertilizantes en sacos', 26.80, 4650.00, 'ENTREGADO'),
(4, 245.0, '2026-11-22', NULL, 'Estructuras metálicas prefabricadas', 24.00, 3400.00, 'EN_RUTA'),
(1, 300.0, '2026-12-10', NULL, 'Rollos de acero laminado', 20.00, 3100.00, 'PROGRAMADO');

-- 8. Inserción múltiple en GUIA_TRANSPORTISTA
INSERT INTO dbo.GUIA_TRANSPORTISTA (id_flete, id_chofer, id_acoplamiento, serie, numero, fecha_emision, id_ubigeo_partida, direccion_partida, id_ubigeo_llegada, direccion_llegada, motivo_traslado, estado) VALUES
(1, 1, 1, 'EG01', 1001, '2026-11-02', '040104', 'Parque Industrial Río Seco, Arequipa', '230101', 'Av. Celestino Vargas 850, Tacna', 'Traslado de mercancía por venta', 'EMITIDA'),
(2, 2, 2, 'EG01', 1002, '2026-11-08', '040104', 'Almacén Central Cerro Colorado, Arequipa', '180101', 'Av. Balta 412, Moquegua', 'Distribución comercial regional', 'EMITIDA'),
(3, 1, 1, 'EG01', 1003, '2026-11-15', '040701', 'Terminal Portuario Matarani / Mollendo', '230101', 'Av. Industrial 1420, Tacna', 'Importación trasladada a almacén destino', 'EMITIDA'),
(4, 3, 2, 'EG01', 1004, '2026-11-22', '040102', 'Base Operativa Alto Selva Alegre, Arequipa', '180301', 'Zona Industrial Pampa Inalámbrica, Ilo', 'Traslado de materiales de construcción', 'EMITIDA');

-- 9. Inserción múltiple en MOVIMIENTO_VIATICO
INSERT INTO dbo.MOVIMIENTO_VIATICO (id_flete, tipo, monto, fecha, lugar, comprobante, observacion) VALUES
(1, 'ADELANTO', 800.00, '2026-11-02', 'Arequipa', 'VALE-0041', 'Viáticos iniciales viaje Arequipa - Tacna'),
(1, 'COMBUSTIBLE', 1150.50, '2026-11-02', 'El Fiscal - Cocachacra', 'F001-008492', 'Abastecimiento 75 galones Diésel B5 S50'),
(1, 'PEAJE', 142.00, '2026-11-02', 'Peaje Uchumayo / Tomasiri', 'B002-001928', 'Peajes ruta sur ida'),
(2, 'COMBUSTIBLE', 680.00, '2026-11-08', 'La Joya - Arequipa', 'F003-004120', 'Abastecimiento ruta Arequipa - Moquegua'),
(3, 'COMBUSTIBLE', 1210.00, '2026-11-15', 'Mollendo', 'F001-009104', 'Tanque lleno salida puerto'),
(4, 'ADELANTO', 600.00, '2026-11-22', 'Arequipa', 'VALE-0048', 'Viáticos ruta Arequipa - Ilo'),
(5, 'ADELANTO', 500.00, '2026-12-04', 'Arequipa', 'VALE-0052', 'Adelanto registrado antes de confirmar la salida');
GO

-- 03. DML - B. Consulta de datos (SELECT con COUNT, SUM, AVG, JOIN y GROUP BY)

-- Consulta 1: Resumen comercial de fletes, tonelaje, facturación total y ticket promedio por cliente
SELECT
    c.razon_social AS Cliente,
    c.ruc AS RUC,
    COUNT(f.id_flete) AS Total_Fletes,
    SUM(f.peso_tn) AS Total_Toneladas,
    SUM(f.monto_flete) AS Ingresos_Totales_Soles,
    CAST(AVG(f.monto_flete) AS DECIMAL(10,2)) AS Ticket_Promedio_Soles
FROM dbo.CLIENTE c
INNER JOIN dbo.FLETE f ON c.id_cliente = f.id_cliente
WHERE f.estado <> 'ANULADO'
GROUP BY c.id_cliente, c.razon_social, c.ruc
ORDER BY Ingresos_Totales_Soles DESC;

-- Consulta 2: Rentabilidad operativa por servicio de flete (Ingresos vs. Viáticos)
SELECT
    f.id_flete AS ID_Flete,
    gt.serie + '-' + RIGHT('000000' + CAST(gt.numero AS VARCHAR(6)), 6) AS Guia_Remision,
    c.razon_social AS Cliente,
    f.monto_flete AS Ingreso_Flete,
    ISNULL(SUM(mv.monto), 0.00) AS Total_Viaticos,
    (f.monto_flete - ISNULL(SUM(mv.monto), 0.00)) AS Margen_Operativo
FROM dbo.FLETE f
INNER JOIN dbo.CLIENTE c ON f.id_cliente = c.id_cliente
INNER JOIN dbo.GUIA_TRANSPORTISTA gt ON f.id_flete = gt.id_flete
LEFT JOIN dbo.MOVIMIENTO_VIATICO mv ON f.id_flete = mv.id_flete
GROUP BY f.id_flete, gt.serie, gt.numero, c.razon_social, f.monto_flete
ORDER BY Margen_Operativo DESC;

-- Consulta 3: Rendimiento por conductor (Cantidad de guías, kilómetros y carga transportada)
SELECT
    ch.nombres + ' ' + ch.apellidos AS Conductor,
    ch.categoria_licencia AS Categoria,
    COUNT(gt.id_guia) AS Guias_Emitidas,
    SUM(f.distancia_km) AS Km_Recorridos,
    SUM(f.peso_tn) AS Toneladas_Movilizadas
FROM dbo.CHOFER ch
INNER JOIN dbo.GUIA_TRANSPORTISTA gt ON ch.id_chofer = gt.id_chofer
INNER JOIN dbo.FLETE f ON gt.id_flete = f.id_flete
WHERE gt.estado = 'EMITIDA'
GROUP BY ch.id_chofer, ch.nombres, ch.apellidos, ch.categoria_licencia
HAVING COUNT(gt.id_guia) >= 1
ORDER BY Km_Recorridos DESC;

-- Consulta 4: Análisis de rutas Origen - Destino con doble JOIN a UBIGEO
SELECT
    up.departamento + ' (' + up.distrito + ')' AS Origen,
    ul.departamento + ' (' + ul.distrito + ')' AS Destino,
    COUNT(gt.id_guia) AS Cantidad_Viajes,
    CAST(AVG(f.distancia_km) AS DECIMAL(7,2)) AS Distancia_Promedio_Km,
    SUM(f.monto_flete) AS Facturacion_Ruta
FROM dbo.GUIA_TRANSPORTISTA gt
INNER JOIN dbo.FLETE f ON gt.id_flete = f.id_flete
INNER JOIN dbo.UBIGEO up ON gt.id_ubigeo_partida = up.id_ubigeo
INNER JOIN dbo.UBIGEO ul ON gt.id_ubigeo_llegada = ul.id_ubigeo
GROUP BY up.departamento, up.distrito, ul.departamento, ul.distrito
ORDER BY Facturacion_Ruta DESC;
GO

-- 04. DML - C. Actualización de datos (UPDATE con múltiples campos y condicionales)


USE DB_Transporte_Rilakkuma;
GO

-- 1. Registrar la entrega de un flete EN_RUTA y sumar recargo por maniobra (RN-FLE-09)
UPDATE dbo.FLETE
SET fecha_llegada = '2026-11-23',
    estado = 'ENTREGADO',
    monto_flete = monto_flete + 150.00
WHERE id_flete = 4
  AND estado = 'EN_RUTA';

-- 2. Actualizar teléfono, correo y dirección fiscal de un cliente activo
UPDATE dbo.CLIENTE
SET telefono = '953998877',
    correo = 'logistica.sur@constaltiplano.pe',
    direccion = 'Av. Ejército 450, Urb. El Siglo, Moquegua'
WHERE ruc = '20455812093'
  AND estado = 'ACTIVO';

-- 3. Renovar la licencia de un chofer activo: nueva categoría y nueva fecha de vencimiento
UPDATE dbo.CHOFER
SET categoria_licencia = 'A-IIIc',
    fecha_venc_licencia = '2030-03-10'
WHERE dni = '45102938'
  AND categoria_licencia = 'A-IIIb'
  AND estado = 'ACTIVO';

-- 4. Actualizar proveedor y modelo de un semirremolque alquilado
UPDATE dbo.SEMIRREMOLQUE
SET proveedor = 'ALQUILERES DEL SUR S.A.C. (CONTRATO 2027)',
    modelo = 'Tolva Granelera 35 TN'
WHERE placa = 'C4T-990'
  AND propiedad = 'ALQUILADO'
  AND estado = 'DISPONIBLE';
GO

-- 05. DML - D. Eliminación de datos (DELETE con múltiples campos y condicionales)

USE DB_Transporte_Rilakkuma;
GO

-- 1. Eliminar adelantos menores a 700 soles registrados por error en un flete que aún está PROGRAMADO
DELETE FROM dbo.MOVIMIENTO_VIATICO
WHERE tipo = 'ADELANTO'
  AND monto < 700.00
  AND id_flete IN (SELECT id_flete FROM dbo.FLETE WHERE estado = 'PROGRAMADO');

-- 2. Eliminar fletes PROGRAMADOS que no tienen guía ni movimientos económicos
DELETE f
FROM dbo.FLETE f
WHERE f.estado = 'PROGRAMADO'
  AND NOT EXISTS (SELECT 1 FROM dbo.GUIA_TRANSPORTISTA g WHERE g.id_flete = f.id_flete)
  AND NOT EXISTS (SELECT 1 FROM dbo.MOVIMIENTO_VIATICO m WHERE m.id_flete = f.id_flete);

-- 3. Eliminar semirremolques alquilados dados de BAJA sin historial de acoplamiento
DELETE s
FROM dbo.SEMIRREMOLQUE s
WHERE s.propiedad = 'ALQUILADO'
  AND s.estado = 'BAJA'
  AND NOT EXISTS (SELECT 1 FROM dbo.ACOPLAMIENTO a WHERE a.id_semirremolque = s.id_semirremolque);

-- 4. Eliminar choferes inactivos o suspendidos que no tengan guías registradas
DELETE c
FROM dbo.CHOFER c
WHERE c.estado IN ('INACTIVO', 'SUSPENDIDO')
  AND NOT EXISTS (SELECT 1 FROM dbo.GUIA_TRANSPORTISTA g WHERE g.id_chofer = c.id_chofer);
GO

