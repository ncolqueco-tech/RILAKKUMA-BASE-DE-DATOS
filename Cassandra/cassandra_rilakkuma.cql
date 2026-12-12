<<<<<<< HEAD
-- 1. Viáticos de alto volumen: particionado por tipo y mes (YYYY-MM), ordenado por fecha
CREATE TABLE IF NOT EXISTS viaticos_por_tipo_mes (
    tipo text,
    anio_mes text,
    fecha date,
    id_movimiento int,
    id_flete int,
    monto decimal,
    lugar text,
    comprobante text,
    observacion text,
    PRIMARY KEY ((tipo, anio_mes), fecha, id_movimiento)
) WITH CLUSTERING ORDER BY (fecha DESC, id_movimiento ASC);

-- 2. Fletes de alto volumen: particionado por estado y mes (YYYY-MM), ordenado por fecha de salida
CREATE TABLE IF NOT EXISTS fletes_por_estado_mes (
    estado text,
    anio_mes text,
    fecha_salida date,
    id_flete int,
    id_cliente int,
    distancia_km decimal,
    fecha_llegada date,
    descripcion_carga text,
    peso_tn decimal,
    monto_flete decimal,
    PRIMARY KEY ((estado, anio_mes), fecha_salida, id_flete)
) WITH CLUSTERING ORDER BY (fecha_salida DESC, id_flete ASC);

- 3. Guías por departamento de llegada y mes (más claro que ubigeo)
CREATE TABLE IF NOT EXISTS guias_por_departamento_mes (
    departamento_llegada text,
	anio_mes text,
	fecha_emision date,
	id_guia int,
	id_flete int,
	id_chofer int,
	id_acoplamiento int,
	serie text,
	numero int,
	provincia_llegada text,
	distrito_llegada text,
	direccion_llegada text,
	motivo_traslado text,
	estado text,
	PRIMARY KEY ((departamento_llegada, anio_mes), fecha_emision, id_guia)
) WITH CLUSTERING ORDER BY (fecha_emision DESC, id_guia ASC);
-- 4. Flota de tractocamiones filtrada por estado y año (catálogo/flota, volumen moderado)
CREATE TABLE IF NOT EXISTS flota_tractocamiones_por_estado (
    estado text,
    anio smallint,
    marca text,
    id_tractocamion int,
    placa text,
    modelo text,
    caracteristicas text,
    PRIMARY KEY ((estado), anio, marca, id_tractocamion)
) WITH CLUSTERING ORDER BY (anio DESC, marca ASC, id_tractocamion ASC);

-- 5. Semirremolques por estado y tipo (sin depender de propiedad)
CREATE TABLE IF NOT EXISTS semirremolques_por_estado_tipo (
    estado text,
    tipo text,
    id_semirremolque int,
    placa text,
    marca text,
    modelo text,
    proveedor text,
    PRIMARY KEY ((estado), tipo, id_semirremolque)
) WITH CLUSTERING ORDER BY (tipo ASC, id_semirremolque ASC);

-- 6. Guías del mes filtradas por motivo de traslado y acoplamiento (tracto + semirremolque)
CREATE TABLE IF NOT EXISTS guias_por_mes_motivo_acoplamiento (
    anio_mes text,
    motivo_traslado text,
    id_acoplamiento int,
    id_chofer int,
    id_guia int,
    id_flete int,
    serie text,
    numero int,
    placa_tractocamion text,
    placa_semirremolque text,
    departamento_llegada text,
    estado text,
    PRIMARY KEY ((anio_mes), motivo_traslado, id_acoplamiento, id_chofer, id_guia)
) WITH CLUSTERING ORDER BY (motivo_traslado ASC, id_acoplamiento ASC, id_chofer ASC, id_guia ASC);

============================================================3.6.5.1 Operaciones DML============================================================
A. Inserción de datos
SQL
-- 1. Registrar un gasto de combustible en el mes para controlar costos operativos
INSERT INTO viaticos_por_tipo_mes (
    tipo, anio_mes, fecha, id_movimiento, id_flete, monto, lugar, comprobante, observacion
) VALUES (
    'COMBUSTIBLE', '2026-11', '2026-11-12', 7001, 5001, 850.00,
    'Grifo Repsol Yura Km 12, Arequipa', 'F002-001984', 'Tanque lleno salida a Ilo'
);

-- 2. Registrar un nuevo flete en ruta para seguimiento comercial y de carga
INSERT INTO fletes_por_estado_mes (
    estado, anio_mes, fecha_salida, id_flete, id_cliente, distancia_km,
    fecha_llegada, descripcion_carga, peso_tn, monto_flete
) VALUES (
    'EN_RUTA', '2026-11', '2026-11-12', 5001, 101, 235.50,
    '2026-11-12', 'Concentrado de cobre en sacos big-bag', 28.40, 4200.00
);

-- 3. Registrar una guía emitida hacia un departamento de destino
INSERT INTO guias_por_departamento_mes (
    departamento_llegada, anio_mes, fecha_emision, id_guia, id_flete, id_chofer,
    id_acoplamiento, serie, numero, provincia_llegada, distrito_llegada,
    direccion_llegada, motivo_traslado, estado
) VALUES (
    'MOQUEGUA', '2026-11', '2026-11-12', 9001, 5001, 201,
    401, 'EG01', 1045, 'Ilo', 'Ilo',
    'Almacen Puerto Ilo, Moquegua', 'Venta', 'EMITIDA'
);

-- 4. Registrar el despacho en la vista por mes, motivo y acoplamiento para auditoría de flota
INSERT INTO guias_por_mes_motivo_acoplamiento (
    anio_mes, motivo_traslado, id_acoplamiento, id_chofer, id_guia, id_flete,
    serie, numero, placa_tractocamion, placa_semirremolque, departamento_llegada, estado
) VALUES (
    '2026-11', 'Venta', 401, 201, 9001, 5001,
    'EG01', 1045, 'V8K-901', 'A7P-882', 'MOQUEGUA', 'EMITIDA'
);
B. ============================================================Consulta de datos============================================================
SQL
-- 1. Control de gastos de combustible en un mes desde una fecha (con total y promedio)
SELECT
    tipo,
    anio_mes,
    COUNT(*) AS total_abastecimientos,
    SUM(monto) AS gasto_total_soles,
    AVG(monto) AS gasto_promedio_soles
FROM viaticos_por_tipo_mes
WHERE tipo = 'COMBUSTIBLE'
  AND anio_mes = '2026-11'
  AND fecha >= '2026-11-10';

-- 2. Cierre o seguimiento de fletes entregados en el mes desde cierta fecha (tonelaje y facturación)
SELECT
    estado,
    anio_mes,
    COUNT(*) AS fletes_entregados,
    SUM(peso_tn) AS toneladas_movidas,
    SUM(monto_flete) AS ingresos_soles
FROM fletes_por_estado_mes
WHERE estado = 'ENTREGADO'
  AND anio_mes = '2026-11'
  AND fecha_salida >= '2026-11-01';

-- 3. Disponibilidad de tractocamiones modernos para asignar nuevo viaje (año 2022 o superior)
SELECT
    placa,
    marca,
    modelo,
    anio,
    caracteristicas
FROM flota_tractocamiones_por_estado
WHERE estado = 'DISPONIBLE'
  AND anio >= 2022;

-- 4. Auditoría de despachos del mes por motivo de traslado y acoplamiento específico
SELECT
    anio_mes,
    motivo_traslado,
    id_acoplamiento,
    id_chofer,
    id_guia,
    serie,
    numero,
    placa_tractocamion,
    placa_semirremolque,
    departamento_llegada,
    estado
FROM guias_por_mes_motivo_acoplamiento
WHERE anio_mes = '2026-11'
  AND motivo_traslado = 'Venta'
  AND id_acoplamiento = 401;
C. Actualización de datos
SQL
-- 1. Corregir comprobante y observación de un viático tras validación contable
UPDATE viaticos_por_tipo_mes
SET comprobante = 'F002-001999',
    observacion = 'Validado por contabilidad con factura electronica'
WHERE tipo = 'COMBUSTIBLE'
  AND anio_mes = '2026-11'
  AND fecha = '2026-11-12'
  AND id_movimiento = 7001
IF EXISTS;

-- 2. Registrar llegada real y monto final de un flete en ruta
UPDATE fletes_por_estado_mes
SET fecha_llegada = '2026-11-12',
    monto_flete = 4350.00,
    descripcion_carga = 'Concentrado de cobre en sacos big-bag - recepcion conforme'
WHERE estado = 'EN_RUTA'
  AND anio_mes = '2026-11'
  AND fecha_salida = '2026-11-12'
  AND id_flete = 5001
IF EXISTS;

============================================================ 3. Actualizar dirección o motivo de traslado de una guía emitida============================================================
UPDATE guias_por_departamento_mes
SET direccion_llegada = 'Terminal Portuario Ilo - Muelle Sur',
    motivo_traslado = 'Traslado entre establecimientos de la misma empresa'
WHERE departamento_llegada = 'MOQUEGUA'
  AND anio_mes = '2026-11'
  AND fecha_emision = '2026-11-12'
  AND id_guia = 9001
IF estado = 'EMITIDA';

-- 4. Actualizar las características técnicas de un tractocamión disponible
UPDATE flota_tractocamiones_por_estado
SET caracteristicas = 'Cabina globetrotter, freno auxiliar, GPS y citv vigente'
WHERE estado = 'DISPONIBLE'
  AND anio = 2022
  AND marca = 'VOLVO'
  AND id_tractocamion = 301
IF EXISTS;
============================================================D. Eliminación de datos============================================================
SQL
-- 1. Limpiar observación y comprobante de un viático registrado de forma preliminar
DELETE observacion, comprobante
FROM viaticos_por_tipo_mes
WHERE tipo = 'COMBUSTIBLE'
  AND anio_mes = '2026-11'
  AND fecha = '2026-11-12'
  AND id_movimiento = 7001
IF EXISTS;

-- 2. Eliminar un flete duplicado o erróneo solo si está ANULADO
DELETE FROM fletes_por_estado_mes
WHERE estado = 'ANULADO'
  AND anio_mes = '2026-11'
  AND fecha_salida = '2026-11-12'
  AND id_flete = 5001
IF EXISTS;
-- 3. Eliminar una guía específica solo si fue ANULADA
DELETE FROM guias_por_departamento_mes
WHERE departamento_llegada = 'MOQUEGUA'
  AND anio_mes = '2026-11'
  AND fecha_emision = '2026-11-12'
  AND id_guia = 9001
IF estado = 'ANULADA';

-- 4. Retirar un registro de guía anulado de la vista por mes, motivo y acoplamiento
DELETE FROM guias_por_mes_motivo_acoplamiento
WHERE anio_mes = '2026-11'
  AND motivo_traslado = 'Venta'
  AND id_acoplamiento = 401
  AND id_chofer = 201
  AND id_guia = 9001
IF estado = 'ANULADA';
=======
-- 1. Viáticos de alto volumen: particionado por tipo y mes (YYYY-MM), ordenado por fecha
CREATE TABLE IF NOT EXISTS viaticos_por_tipo_mes (
    tipo text,
    anio_mes text,
    fecha date,
    id_movimiento int,
    id_flete int,
    monto decimal,
    lugar text,
    comprobante text,
    observacion text,
    PRIMARY KEY ((tipo, anio_mes), fecha, id_movimiento)
) WITH CLUSTERING ORDER BY (fecha DESC, id_movimiento ASC);

-- 2. Fletes de alto volumen: particionado por estado y mes (YYYY-MM), ordenado por fecha de salida
CREATE TABLE IF NOT EXISTS fletes_por_estado_mes (
    estado text,
    anio_mes text,
    fecha_salida date,
    id_flete int,
    id_cliente int,
    distancia_km decimal,
    fecha_llegada date,
    descripcion_carga text,
    peso_tn decimal,
    monto_flete decimal,
    PRIMARY KEY ((estado, anio_mes), fecha_salida, id_flete)
) WITH CLUSTERING ORDER BY (fecha_salida DESC, id_flete ASC);

- 3. Guías por departamento de llegada y mes (más claro que ubigeo)
CREATE TABLE IF NOT EXISTS guias_por_departamento_mes (
    departamento_llegada text,
	anio_mes text,
	fecha_emision date,
	id_guia int,
	id_flete int,
	id_chofer int,
	id_acoplamiento int,
	serie text,
	numero int,
	provincia_llegada text,
	distrito_llegada text,
	direccion_llegada text,
	motivo_traslado text,
	estado text,
	PRIMARY KEY ((departamento_llegada, anio_mes), fecha_emision, id_guia)
) WITH CLUSTERING ORDER BY (fecha_emision DESC, id_guia ASC);
-- 4. Flota de tractocamiones filtrada por estado y año (catálogo/flota, volumen moderado)
CREATE TABLE IF NOT EXISTS flota_tractocamiones_por_estado (
    estado text,
    anio smallint,
    marca text,
    id_tractocamion int,
    placa text,
    modelo text,
    caracteristicas text,
    PRIMARY KEY ((estado), anio, marca, id_tractocamion)
) WITH CLUSTERING ORDER BY (anio DESC, marca ASC, id_tractocamion ASC);

-- 5. Semirremolques por estado y tipo (sin depender de propiedad)
CREATE TABLE IF NOT EXISTS semirremolques_por_estado_tipo (
    estado text,
    tipo text,
    id_semirremolque int,
    placa text,
    marca text,
    modelo text,
    proveedor text,
    PRIMARY KEY ((estado), tipo, id_semirremolque)
) WITH CLUSTERING ORDER BY (tipo ASC, id_semirremolque ASC);

-- 6. Guías del mes filtradas por motivo de traslado y acoplamiento (tracto + semirremolque)
CREATE TABLE IF NOT EXISTS guias_por_mes_motivo_acoplamiento (
    anio_mes text,
    motivo_traslado text,
    id_acoplamiento int,
    id_chofer int,
    id_guia int,
    id_flete int,
    serie text,
    numero int,
    placa_tractocamion text,
    placa_semirremolque text,
    departamento_llegada text,
    estado text,
    PRIMARY KEY ((anio_mes), motivo_traslado, id_acoplamiento, id_chofer, id_guia)
) WITH CLUSTERING ORDER BY (motivo_traslado ASC, id_acoplamiento ASC, id_chofer ASC, id_guia ASC);

============================================================3.6.5.1 Operaciones DML============================================================
A. Inserción de datos
SQL
-- 1. Registrar un gasto de combustible en el mes para controlar costos operativos
INSERT INTO viaticos_por_tipo_mes (
    tipo, anio_mes, fecha, id_movimiento, id_flete, monto, lugar, comprobante, observacion
) VALUES (
    'COMBUSTIBLE', '2026-11', '2026-11-12', 7001, 5001, 850.00,
    'Grifo Repsol Yura Km 12, Arequipa', 'F002-001984', 'Tanque lleno salida a Ilo'
);

-- 2. Registrar un nuevo flete en ruta para seguimiento comercial y de carga
INSERT INTO fletes_por_estado_mes (
    estado, anio_mes, fecha_salida, id_flete, id_cliente, distancia_km,
    fecha_llegada, descripcion_carga, peso_tn, monto_flete
) VALUES (
    'EN_RUTA', '2026-11', '2026-11-12', 5001, 101, 235.50,
    '2026-11-12', 'Concentrado de cobre en sacos big-bag', 28.40, 4200.00
);

-- 3. Registrar una guía emitida hacia un departamento de destino
INSERT INTO guias_por_departamento_mes (
    departamento_llegada, anio_mes, fecha_emision, id_guia, id_flete, id_chofer,
    id_acoplamiento, serie, numero, provincia_llegada, distrito_llegada,
    direccion_llegada, motivo_traslado, estado
) VALUES (
    'MOQUEGUA', '2026-11', '2026-11-12', 9001, 5001, 201,
    401, 'EG01', 1045, 'Ilo', 'Ilo',
    'Almacen Puerto Ilo, Moquegua', 'Venta', 'EMITIDA'
);

-- 4. Registrar el despacho en la vista por mes, motivo y acoplamiento para auditoría de flota
INSERT INTO guias_por_mes_motivo_acoplamiento (
    anio_mes, motivo_traslado, id_acoplamiento, id_chofer, id_guia, id_flete,
    serie, numero, placa_tractocamion, placa_semirremolque, departamento_llegada, estado
) VALUES (
    '2026-11', 'Venta', 401, 201, 9001, 5001,
    'EG01', 1045, 'V8K-901', 'A7P-882', 'MOQUEGUA', 'EMITIDA'
);
B. ============================================================Consulta de datos============================================================
SQL
-- 1. Control de gastos de combustible en un mes desde una fecha (con total y promedio)
SELECT
    tipo,
    anio_mes,
    COUNT(*) AS total_abastecimientos,
    SUM(monto) AS gasto_total_soles,
    AVG(monto) AS gasto_promedio_soles
FROM viaticos_por_tipo_mes
WHERE tipo = 'COMBUSTIBLE'
  AND anio_mes = '2026-11'
  AND fecha >= '2026-11-10';

-- 2. Cierre o seguimiento de fletes entregados en el mes desde cierta fecha (tonelaje y facturación)
SELECT
    estado,
    anio_mes,
    COUNT(*) AS fletes_entregados,
    SUM(peso_tn) AS toneladas_movidas,
    SUM(monto_flete) AS ingresos_soles
FROM fletes_por_estado_mes
WHERE estado = 'ENTREGADO'
  AND anio_mes = '2026-11'
  AND fecha_salida >= '2026-11-01';

-- 3. Disponibilidad de tractocamiones modernos para asignar nuevo viaje (año 2022 o superior)
SELECT
    placa,
    marca,
    modelo,
    anio,
    caracteristicas
FROM flota_tractocamiones_por_estado
WHERE estado = 'DISPONIBLE'
  AND anio >= 2022;

-- 4. Auditoría de despachos del mes por motivo de traslado y acoplamiento específico
SELECT
    anio_mes,
    motivo_traslado,
    id_acoplamiento,
    id_chofer,
    id_guia,
    serie,
    numero,
    placa_tractocamion,
    placa_semirremolque,
    departamento_llegada,
    estado
FROM guias_por_mes_motivo_acoplamiento
WHERE anio_mes = '2026-11'
  AND motivo_traslado = 'Venta'
  AND id_acoplamiento = 401;
C. Actualización de datos
SQL
-- 1. Corregir comprobante y observación de un viático tras validación contable
UPDATE viaticos_por_tipo_mes
SET comprobante = 'F002-001999',
    observacion = 'Validado por contabilidad con factura electronica'
WHERE tipo = 'COMBUSTIBLE'
  AND anio_mes = '2026-11'
  AND fecha = '2026-11-12'
  AND id_movimiento = 7001
IF EXISTS;

-- 2. Registrar llegada real y monto final de un flete en ruta
UPDATE fletes_por_estado_mes
SET fecha_llegada = '2026-11-12',
    monto_flete = 4350.00,
    descripcion_carga = 'Concentrado de cobre en sacos big-bag - recepcion conforme'
WHERE estado = 'EN_RUTA'
  AND anio_mes = '2026-11'
  AND fecha_salida = '2026-11-12'
  AND id_flete = 5001
IF EXISTS;

============================================================ 3. Actualizar dirección o motivo de traslado de una guía emitida============================================================
UPDATE guias_por_departamento_mes
SET direccion_llegada = 'Terminal Portuario Ilo - Muelle Sur',
    motivo_traslado = 'Traslado entre establecimientos de la misma empresa'
WHERE departamento_llegada = 'MOQUEGUA'
  AND anio_mes = '2026-11'
  AND fecha_emision = '2026-11-12'
  AND id_guia = 9001
IF estado = 'EMITIDA';

-- 4. Actualizar las características técnicas de un tractocamión disponible
UPDATE flota_tractocamiones_por_estado
SET caracteristicas = 'Cabina globetrotter, freno auxiliar, GPS y citv vigente'
WHERE estado = 'DISPONIBLE'
  AND anio = 2022
  AND marca = 'VOLVO'
  AND id_tractocamion = 301
IF EXISTS;
============================================================D. Eliminación de datos============================================================
SQL
-- 1. Limpiar observación y comprobante de un viático registrado de forma preliminar
DELETE observacion, comprobante
FROM viaticos_por_tipo_mes
WHERE tipo = 'COMBUSTIBLE'
  AND anio_mes = '2026-11'
  AND fecha = '2026-11-12'
  AND id_movimiento = 7001
IF EXISTS;

-- 2. Eliminar un flete duplicado o erróneo solo si está ANULADO
DELETE FROM fletes_por_estado_mes
WHERE estado = 'ANULADO'
  AND anio_mes = '2026-11'
  AND fecha_salida = '2026-11-12'
  AND id_flete = 5001
IF EXISTS;
-- 3. Eliminar una guía específica solo si fue ANULADA
DELETE FROM guias_por_departamento_mes
WHERE departamento_llegada = 'MOQUEGUA'
  AND anio_mes = '2026-11'
  AND fecha_emision = '2026-11-12'
  AND id_guia = 9001
IF estado = 'ANULADA';

-- 4. Retirar un registro de guía anulado de la vista por mes, motivo y acoplamiento
DELETE FROM guias_por_mes_motivo_acoplamiento
WHERE anio_mes = '2026-11'
  AND motivo_traslado = 'Venta'
  AND id_acoplamiento = 401
  AND id_chofer = 201
  AND id_guia = 9001
IF estado = 'ANULADA';
>>>>>>> b179dc97ca4b36579cef43b22ba5b6778e00e360
