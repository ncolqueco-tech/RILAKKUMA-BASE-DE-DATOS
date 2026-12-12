<<<<<<< HEAD

=======
>>>>>>> b179dc97ca4b36579cef43b22ba5b6778e00e360

-- 1. UBIGEO (catálogo geográfico)
CREATE TABLE ubigeo (
    id_ubigeo        CHAR(6)     PRIMARY KEY,
    departamento     VARCHAR(60) NOT NULL,
    provincia        VARCHAR(60) NOT NULL,
    distrito         VARCHAR(60) NOT NULL,
    catalogo_oficial VARCHAR(60) NOT NULL DEFAULT 'CATALOGO OFICIAL UBIGEO DEL PROYECTO',
    estado           VARCHAR(10) NOT NULL DEFAULT 'ACTIVO',
    CONSTRAINT chk_ubigeo_cod    CHECK (id_ubigeo ~ '^[0-9]{6}$'),
    CONSTRAINT chk_ubigeo_estado CHECK (estado IN ('ACTIVO', 'INACTIVO'))
);

-- 2. CLIENTE
CREATE TABLE cliente (
    id_cliente   SERIAL       PRIMARY KEY,
    razon_social VARCHAR(120) NOT NULL,
    ruc          CHAR(11)     NOT NULL UNIQUE,
    direccion    VARCHAR(150) NOT NULL,
    telefono     VARCHAR(15),
    correo       VARCHAR(100),
    estado       VARCHAR(10)  NOT NULL DEFAULT 'ACTIVO',
    CONSTRAINT chk_cli_ruc    CHECK (ruc ~ '^[0-9]{11}$'),
    CONSTRAINT chk_cli_estado CHECK (estado IN ('ACTIVO', 'INACTIVO'))
);

-- 3. CHOFER
CREATE TABLE chofer (
    id_chofer           SERIAL      PRIMARY KEY,
    nombres             VARCHAR(60) NOT NULL,
    apellidos           VARCHAR(60) NOT NULL,
    dni                 CHAR(8)     NOT NULL UNIQUE,
    nro_licencia        VARCHAR(12) NOT NULL UNIQUE,
    categoria_licencia  VARCHAR(6)  NOT NULL,
    fecha_venc_licencia DATE        NOT NULL,
    estado              VARCHAR(12) NOT NULL DEFAULT 'ACTIVO',
    CONSTRAINT chk_cho_dni    CHECK (dni ~ '^[0-9]{8}$'),
    CONSTRAINT chk_cho_cat    CHECK (categoria_licencia IN ('A-IIIb', 'A-IIIc')),
    CONSTRAINT chk_cho_estado CHECK (estado IN ('ACTIVO', 'INACTIVO', 'SUSPENDIDO'))
);

-- 4. TRACTOCAMION
CREATE TABLE tractocamion (
    id_tractocamion SERIAL       PRIMARY KEY,
    placa           VARCHAR(10)  NOT NULL UNIQUE,
    marca           VARCHAR(40)  NOT NULL,
    modelo          VARCHAR(40)  NOT NULL,
    anio            SMALLINT,
    caracteristicas VARCHAR(200),
    estado          VARCHAR(15)  NOT NULL DEFAULT 'DISPONIBLE',
    CONSTRAINT chk_tra_anio   CHECK (anio IS NULL OR (anio >= 1990 AND anio <= 2030)),
    CONSTRAINT chk_tra_estado CHECK (estado IN ('DISPONIBLE', 'EN_SERVICIO', 'MANTENIMIENTO', 'BAJA'))
);

-- 5. SEMIRREMOLQUE
CREATE TABLE semirremolque (
    id_semirremolque SERIAL       PRIMARY KEY,
    placa            VARCHAR(10)  NOT NULL UNIQUE,
    marca            VARCHAR(40),
    modelo           VARCHAR(40),
    tipo             VARCHAR(40)  NOT NULL,
    propiedad        VARCHAR(10)  NOT NULL,
    proveedor        VARCHAR(100),
    estado           VARCHAR(15)  NOT NULL DEFAULT 'DISPONIBLE',
    CONSTRAINT chk_sem_prop   CHECK (propiedad IN ('PROPIO', 'ALQUILADO')),
    -- El proveedor es obligatorio solo cuando la unidad es alquilada
    CONSTRAINT chk_sem_prov   CHECK (
        (propiedad = 'PROPIO'    AND proveedor IS NULL) OR
        (propiedad = 'ALQUILADO' AND proveedor IS NOT NULL)
    ),
    CONSTRAINT chk_sem_estado CHECK (estado IN ('DISPONIBLE', 'EN_SERVICIO', 'MANTENIMIENTO', 'BAJA'))
);

-- 6. ACOPLAMIENTO (vínculo histórico tractocamión - semirremolque)
CREATE TABLE acoplamiento (
    id_acoplamiento  SERIAL  PRIMARY KEY,
    id_tractocamion  INTEGER NOT NULL REFERENCES tractocamion (id_tractocamion),
    id_semirremolque INTEGER NOT NULL REFERENCES semirremolque (id_semirremolque),
    fecha_inicio     DATE    NOT NULL,
    fecha_fin        DATE,
    CONSTRAINT chk_aco_fechas CHECK (fecha_fin IS NULL OR fecha_fin >= fecha_inicio)
);

-- RN-ACO-02 / RN-ACO-03: una unidad no puede tener dos acoplamientos vigentes
-- (fecha_fin NULL) a la vez. Índices únicos parciales.
CREATE UNIQUE INDEX uq_aco_tracto_vigente ON acoplamiento (id_tractocamion)  WHERE fecha_fin IS NULL;
CREATE UNIQUE INDEX uq_aco_semi_vigente   ON acoplamiento (id_semirremolque) WHERE fecha_fin IS NULL;

-- 7. FLETE
CREATE TABLE flete (
    id_flete          SERIAL        PRIMARY KEY,
    id_cliente        INTEGER       NOT NULL REFERENCES cliente (id_cliente),
    distancia_km      NUMERIC(7,1)  NOT NULL CHECK (distancia_km > 0),
    fecha_salida      DATE          NOT NULL,
    fecha_llegada     DATE,
    descripcion_carga VARCHAR(150)  NOT NULL,
    peso_tn           NUMERIC(6,2)  NOT NULL CHECK (peso_tn > 0),
    monto_flete       NUMERIC(10,2) NOT NULL CHECK (monto_flete > 0),
    estado            VARCHAR(10)   NOT NULL DEFAULT 'PROGRAMADO',
    CONSTRAINT chk_fle_fechas CHECK (fecha_llegada IS NULL OR fecha_llegada >= fecha_salida),
    CONSTRAINT chk_fle_estado CHECK (estado IN ('PROGRAMADO', 'EN_RUTA', 'ENTREGADO', 'LIQUIDADO', 'ANULADO'))
);

-- 8. GUIA_TRANSPORTISTA
CREATE TABLE guia_transportista (
    id_guia           SERIAL       PRIMARY KEY,
    id_flete          INTEGER      NOT NULL UNIQUE REFERENCES flete (id_flete),
    id_chofer         INTEGER      NOT NULL REFERENCES chofer (id_chofer),
    id_acoplamiento   INTEGER      NOT NULL REFERENCES acoplamiento (id_acoplamiento),
    serie             CHAR(4)      NOT NULL,
    ---SERIE DE LA GUIA DE REMISIÓN DEL TRANSPORTISTA 
    numero            INTEGER      NOT NULL CHECK (numero > 0),
    fecha_emision     DATE         NOT NULL,
    id_ubigeo_partida CHAR(6)      NOT NULL REFERENCES ubigeo (id_ubigeo),
    direccion_partida VARCHAR(150) NOT NULL,
    id_ubigeo_llegada CHAR(6)      NOT NULL REFERENCES ubigeo (id_ubigeo),
    direccion_llegada VARCHAR(150) NOT NULL,
    motivo_traslado   VARCHAR(40)  NOT NULL,
    estado            VARCHAR(10)  NOT NULL DEFAULT 'EMITIDA',
    CONSTRAINT uq_guia_serie_num UNIQUE (serie, numero),
    CONSTRAINT chk_guia_estado   CHECK (estado IN ('EMITIDA', 'ANULADA'))
);

-- RN-GUI-06: la fecha de emisión de la guía no puede ser posterior a la
-- fecha de salida del flete. (En Oracle: trigger; en PostgreSQL: función + trigger.)
CREATE OR REPLACE FUNCTION fn_validar_fecha_guia()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_fecha_salida DATE;
BEGIN
    SELECT fecha_salida
      INTO v_fecha_salida
      FROM flete
     WHERE id_flete = NEW.id_flete;

    IF NEW.fecha_emision > v_fecha_salida THEN
        RAISE EXCEPTION 'La fecha_emision de la guía no puede ser posterior a la fecha_salida del flete.';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validar_fecha_guia
BEFORE INSERT OR UPDATE ON guia_transportista
FOR EACH ROW
EXECUTE FUNCTION fn_validar_fecha_guia();

-- 9. MOVIMIENTO_VIATICO
CREATE TABLE movimiento_viatico (
    id_movimiento SERIAL        PRIMARY KEY,
    id_flete      INTEGER       NOT NULL REFERENCES flete (id_flete),
    tipo          VARCHAR(11)   NOT NULL,
    monto         NUMERIC(10,2) NOT NULL CHECK (monto > 0),
    fecha         DATE          NOT NULL,
    lugar         VARCHAR(80),
    comprobante   VARCHAR(30),
    observacion   VARCHAR(150),
    CONSTRAINT chk_mov_tipo CHECK (tipo IN ('ADELANTO', 'PEAJE', 'COMBUSTIBLE', 'OTRO'))
);


<<<<<<< HEAD
-- ====================================================================
-- 02. DML - A. Inserción de datos (9 sentencias INSERT con múltiples campos)
=======
-- 02. DML - A. Inserción de datos (9 sentencias INSERT con múltiples campos
>>>>>>> b179dc97ca4b36579cef43b22ba5b6778e00e360
-- ====================================================================

-- A.1 UBIGEO: distritos del sur del Perú (Arequipa, Moquegua, Tacna)
INSERT INTO ubigeo (id_ubigeo, departamento, provincia, distrito) VALUES
    ('040101', 'AREQUIPA', 'AREQUIPA',      'AREQUIPA'),
    ('040104', 'AREQUIPA', 'AREQUIPA',      'CERRO COLORADO'),
    ('180101', 'MOQUEGUA', 'MARISCAL NIETO', 'MOQUEGUA'),
    ('180301', 'MOQUEGUA', 'ILO',           'ILO'),
    ('230101', 'TACNA',    'TACNA',         'TACNA'),
    ('230108', 'TACNA',    'TACNA',         'POCOLLAY');

-- A.2 CLIENTE
INSERT INTO cliente (razon_social, ruc, direccion, telefono, correo, estado) VALUES
    ('DISTRIBUIDORA SUR PERU S.A.C.',           '20451289631', 'Parque Industrial Rio Seco Mz C Lt 12', '959842110', 'despachos@distsurperu.pe',       'ACTIVO'),
    ('AGROINDUSTRIAS DEL VALLE TACNA E.I.R.L.', '20532987410', 'Av. Industrial 1420, Pocollay',         '952410338', 'operaciones@agrovalletacna.com', 'ACTIVO'),
    ('CONSTRUCTORA ALTIPLANO S.R.L.',           '20455812093', 'Calle Los Alamos 310, Moquegua',        '953774120', 'compras@constaltiplano.pe',      'INACTIVO');

-- A.3 CHOFER
INSERT INTO chofer (nombres, apellidos, dni, nro_licencia, categoria_licencia, fecha_venc_licencia, estado) VALUES
    ('Carlos Alberto', 'Mamani Quispe',       '41859632', 'H41859632', 'A-IIIc', '2028-06-15', 'ACTIVO'),
    ('Jorge Luis',     'Condori Huanca',      '43920184', 'H43920184', 'A-IIIc', '2027-11-20', 'ACTIVO'),
    ('Miguel Angel',   'Paredes Ticona',      '45102938', 'H45102938', 'A-IIIb', '2027-03-10', 'ACTIVO'),
    ('Roberto',        'Choquehuanca Apaza',  '40771234', 'H40771234', 'A-IIIc', '2026-12-30', 'SUSPENDIDO');

-- A.4 TRACTOCAMION (flota propia de 2 unidades)
INSERT INTO tractocamion (placa, marca, modelo, anio, caracteristicas, estado) VALUES
    ('V8K-912', 'VOLVO',  'FH 540',    2021, 'Traccion 6x4 | 540 HP | 185200.5 km | Retardador Hidraulico VEB+',  'DISPONIBLE'),
    ('V9M-845', 'SCANIA', 'R500 A6x4', 2022, 'Traccion 6x4 | 500 HP | 142100.0 km | Scania Retarder Opticruise',   'DISPONIBLE');

-- A.5 SEMIRREMOLQUE (propios y alquilados)
INSERT INTO semirremolque (placa, marca, modelo, tipo, propiedad, proveedor, estado) VALUES
    ('V1A-981', 'RANDON',    'SR CA 03',       'Plataforma',          'PROPIO',    NULL,                                       'DISPONIBLE'),
    ('V2B-974', 'FACCHINI',  'Furgon Seco 3E', 'Furgon cerrado',      'PROPIO',    NULL,                                       'DISPONIBLE'),
    ('C4T-990', 'LIBRELATO', 'Tolva Granelera','Tolva encapsulada',   'ALQUILADO', 'ALQUILERES DEL SUR S.A.C.',                'DISPONIBLE'),
    ('B8P-965', 'GUERRA',    'Cama Baja 3E',   'Cama baja maquinaria','ALQUILADO', 'MAQUINARIAS Y REMOLQUES MISTI E.I.R.L.',   'BAJA');

-- A.6 ACOPLAMIENTO (un acoplamiento histórico cerrado y dos vigentes)
INSERT INTO acoplamiento (id_tractocamion, id_semirremolque, fecha_inicio, fecha_fin) VALUES
    ((SELECT id_tractocamion  FROM tractocamion  WHERE placa = 'V8K-912'),
     (SELECT id_semirremolque FROM semirremolque WHERE placa = 'V2B-974'), '2026-06-01', '2026-09-30'),
    ((SELECT id_tractocamion  FROM tractocamion  WHERE placa = 'V8K-912'),
     (SELECT id_semirremolque FROM semirremolque WHERE placa = 'V1A-981'), '2026-10-01', NULL),
    ((SELECT id_tractocamion  FROM tractocamion  WHERE placa = 'V9M-845'),
     (SELECT id_semirremolque FROM semirremolque WHERE placa = 'V2B-974'), '2026-10-01', NULL);

-- A.7 FLETE
INSERT INTO flete (id_cliente, distancia_km, fecha_salida, fecha_llegada, descripcion_carga, peso_tn, monto_flete, estado) VALUES
    ((SELECT id_cliente FROM cliente WHERE ruc = '20451289631'), 410.0, '2026-10-05', '2026-10-06', 'Abarrotes en paletas',            28.50, 3200.00, 'LIQUIDADO'),
    ((SELECT id_cliente FROM cliente WHERE ruc = '20532987410'), 410.0, '2026-10-20', '2026-10-21', 'Pimiento paprika en sacos',      24.00, 2900.00, 'LIQUIDADO'),
    ((SELECT id_cliente FROM cliente WHERE ruc = '20451289631'), 300.0, '2026-11-10', '2026-11-11', 'Cemento en bolsas',             30.00, 3500.00, 'ENTREGADO'),
    ((SELECT id_cliente FROM cliente WHERE ruc = '20532987410'), 150.0, '2026-11-25', NULL,         'Fertilizantes granulados',      32.00, 2400.00, 'EN_RUTA'),
    ((SELECT id_cliente FROM cliente WHERE ruc = '20451289631'), 220.0, '2026-12-10', NULL,         'Bebidas embotelladas',          22.00, 2100.00, 'PROGRAMADO');

-- A.8 GUIA_TRANSPORTISTA (una por flete; el último flete aún no tiene guía)
INSERT INTO guia_transportista
    (id_flete, id_chofer, id_acoplamiento, serie, numero, fecha_emision,
     id_ubigeo_partida, direccion_partida, id_ubigeo_llegada, direccion_llegada, motivo_traslado, estado) VALUES
    ((SELECT id_flete FROM flete WHERE fecha_salida = '2026-10-05'),
     (SELECT id_chofer FROM chofer WHERE dni = '41859632'),
     (SELECT a.id_acoplamiento FROM acoplamiento a JOIN tractocamion t ON t.id_tractocamion = a.id_tractocamion
       WHERE t.placa = 'V8K-912' AND a.fecha_fin IS NULL),
     'T001', 1, '2026-10-05', '040104', 'Parque Industrial Rio Seco Mz C Lt 12', '230101', 'Zona Industrial Tacna Mz B Lt 4', 'VENTA', 'EMITIDA'),
    ((SELECT id_flete FROM flete WHERE fecha_salida = '2026-10-20'),
     (SELECT id_chofer FROM chofer WHERE dni = '43920184'),
     (SELECT a.id_acoplamiento FROM acoplamiento a JOIN tractocamion t ON t.id_tractocamion = a.id_tractocamion
       WHERE t.placa = 'V9M-845' AND a.fecha_fin IS NULL),
     'T001', 2, '2026-10-20', '230108', 'Av. Industrial 1420, Pocollay', '040101', 'Av. Venezuela 1200, Arequipa', 'VENTA', 'EMITIDA'),
    ((SELECT id_flete FROM flete WHERE fecha_salida = '2026-11-10'),
     (SELECT id_chofer FROM chofer WHERE dni = '41859632'),
     (SELECT a.id_acoplamiento FROM acoplamiento a JOIN tractocamion t ON t.id_tractocamion = a.id_tractocamion
       WHERE t.placa = 'V8K-912' AND a.fecha_fin IS NULL),
     'T001', 3, '2026-11-09', '040104', 'Parque Industrial Rio Seco Mz C Lt 12', '180301', 'Puerto de Ilo, Muelle Sur', 'VENTA', 'EMITIDA'),
    ((SELECT id_flete FROM flete WHERE fecha_salida = '2026-11-25'),
     (SELECT id_chofer FROM chofer WHERE dni = '45102938'),
     (SELECT a.id_acoplamiento FROM acoplamiento a JOIN tractocamion t ON t.id_tractocamion = a.id_tractocamion
       WHERE t.placa = 'V9M-845' AND a.fecha_fin IS NULL),
     'T001', 4, '2026-11-25', '230108', 'Av. Industrial 1420, Pocollay', '180101', 'Fundo La Rinconada, Moquegua', 'VENTA', 'EMITIDA');

-- A.9 MOVIMIENTO_VIATICO
INSERT INTO movimiento_viatico (id_flete, tipo, monto, fecha, lugar, comprobante, observacion) VALUES
    ((SELECT id_flete FROM guia_transportista WHERE serie = 'T001' AND numero = 1), 'ADELANTO',    800.00, '2026-10-05', 'Arequipa',  NULL,         'Adelanto de viáticos al conductor'),
    ((SELECT id_flete FROM guia_transportista WHERE serie = 'T001' AND numero = 1), 'COMBUSTIBLE', 950.00, '2026-10-05', 'Arequipa',  'F001-00412', 'Diésel B5'),
    ((SELECT id_flete FROM guia_transportista WHERE serie = 'T001' AND numero = 1), 'PEAJE',       120.00, '2026-10-05', 'Camiana',   'P-8841',     NULL),
    ((SELECT id_flete FROM guia_transportista WHERE serie = 'T001' AND numero = 2), 'ADELANTO',    700.00, '2026-10-20', 'Tacna',     NULL,         'Adelanto de viáticos al conductor'),
    ((SELECT id_flete FROM guia_transportista WHERE serie = 'T001' AND numero = 2), 'COMBUSTIBLE', 880.00, '2026-10-20', 'Tacna',     'F001-00533', 'Diésel B5'),
    ((SELECT id_flete FROM guia_transportista WHERE serie = 'T001' AND numero = 3), 'ADELANTO',    600.00, '2026-11-09', 'Arequipa',  NULL,         NULL),
    ((SELECT id_flete FROM guia_transportista WHERE serie = 'T001' AND numero = 3), 'PEAJE',        70.00, '2026-11-10', 'Fiscal',    'P-9120',     NULL),
    ((SELECT id_flete FROM guia_transportista WHERE serie = 'T001' AND numero = 4), 'ADELANTO',    500.00, '2026-11-25', 'Tacna',     NULL,         'Adelanto menor por ruta corta');

-- ====================================================================
-- 03. DML - B. Consulta de datos (SELECT con COUNT, SUM, AVG, JOIN y GROUP BY)
-- ====================================================================
<<<<<<< HEAD
=======
-- RILAKKUMA TRANSPORTE - PostgreSQL
-- 03. DML - B. Consulta de datos (SELECT con COUNT, SUM, AVG, JOIN y GROUP BY)
>>>>>>> b179dc97ca4b36579cef43b22ba5b6778e00e360
-- Consulta 1: Cantidad de fletes por cliente
SELECT
    c.razon_social,
    COUNT(f.id_flete) AS total_fletes
FROM cliente c
JOIN flete f ON c.id_cliente = f.id_cliente
GROUP BY c.razon_social;

-- Consulta 2: Total de viáticos por flete
SELECT
    f.id_flete,
    SUM(mv.monto) AS total_viaticos
FROM flete f
JOIN movimiento_viatico mv ON f.id_flete = mv.id_flete
GROUP BY f.id_flete;
-- Consulta 3: Cantidad de guías por chofer
SELECT
    ch.nombres,
    COUNT(g.id_guia) AS total_guias
FROM chofer ch
JOIN guia_transportista g ON ch.id_chofer = g.id_chofer
GROUP BY ch.nombres;

-- Consulta 4: Peso promedio transportado por cliente
SELECT
    c.razon_social,
    ROUND(AVG(f.peso_tn), 2) AS peso_promedio
FROM cliente c
JOIN flete f ON c.id_cliente = f.id_cliente
GROUP BY c.razon_social;


-- ====================================================================
-- 04. DML - C. Actualización de datos (UPDATE con múltiples campos y condicionales)
-- ====================================================================

-- C.1 Actualizar teléfono, correo y dirección de un cliente activo
UPDATE cliente
SET telefono  = '959842115',
    correo    = LOWER('DESPACHOS@DISTSURPERU.PE'),
    direccion = 'Parque Industrial Rio Seco Mz C Lt 12 - Cerro Colorado'
WHERE ruc = '20451289631'
  AND estado = 'ACTIVO';

-- C.2 Reactivar chofer suspendido tras renovar su licencia (+12 meses)
UPDATE chofer
SET fecha_venc_licencia = fecha_venc_licencia + INTERVAL '12 months',
    estado = 'ACTIVO'
WHERE dni = '40771234'
  AND categoria_licencia = 'A-IIIc'
  AND estado = 'SUSPENDIDO';

-- C.3 Poner en servicio un tractocamión y registrar la ruta asignada
UPDATE tractocamion
SET estado = 'EN_SERVICIO',
    caracteristicas = caracteristicas || ' | Asignado a ruta Arequipa-Tacna'
WHERE placa = 'V8K-912'
  AND marca = 'VOLVO'
  AND estado = 'DISPONIBLE';

-- C.4 Registrar la entrega de un flete en ruta y sumar recargo por maniobra
UPDATE flete
SET estado        = 'ENTREGADO',
    fecha_llegada = '2026-11-26',
    monto_flete   = monto_flete + 150.00
WHERE id_cliente = (SELECT id_cliente FROM cliente WHERE ruc = '20532987410')
  AND estado = 'EN_RUTA'
  AND peso_tn > 20;


-- ====================================================================
-- 05. DML - D. Eliminación de datos (DELETE con múltiples campos y condicionales)
-- ====================================================================

-- D.1 Eliminar viáticos de tipo ADELANTO menores a 700 soles de la guía T001-4
DELETE FROM movimiento_viatico
WHERE tipo = 'ADELANTO'
  AND monto < 700
  AND id_flete = (SELECT id_flete FROM guia_transportista WHERE serie = 'T001' AND numero = 4);

-- D.2 Eliminar semirremolques alquilados dados de baja y sin historial de acoplamiento
DELETE FROM semirremolque s
WHERE s.propiedad = 'ALQUILADO'
  AND s.estado = 'BAJA'
  AND NOT EXISTS (SELECT 1 FROM acoplamiento a WHERE a.id_semirremolque = s.id_semirremolque);

-- D.3 Eliminar clientes inactivos que nunca contrataron un flete (RN-CLI-04)
DELETE FROM cliente c
WHERE c.estado = 'INACTIVO'
  AND c.ruc = '20455812093'
  AND NOT EXISTS (SELECT 1 FROM flete f WHERE f.id_cliente = c.id_cliente);

-- D.4 Eliminar fletes programados que aún no tienen guía ni movimientos económicos
DELETE FROM flete f
WHERE f.estado = 'PROGRAMADO'
  AND f.fecha_salida > CURRENT_DATE
  AND NOT EXISTS (SELECT 1 FROM guia_transportista g  WHERE g.id_flete = f.id_flete)
  AND NOT EXISTS (SELECT 1 FROM movimiento_viatico mv WHERE mv.id_flete = f.id_flete);

