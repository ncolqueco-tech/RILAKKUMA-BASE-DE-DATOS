<<<<<<< HEAD

CREATE DATABASE rilakkuma_transporte;

=======
-- ====================================================================
-- RILAKKUMA TRANSPORTE - Implementación en PostgreSQL
-- ====================================================================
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
