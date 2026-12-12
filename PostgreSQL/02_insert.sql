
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

INSERT INTO flete (
    id_cliente, distancia_km, fecha_salida, fecha_llegada,
    descripcion_carga, peso_tn, monto_flete, estado
) VALUES
    ((SELECT id_cliente FROM cliente WHERE ruc = '20451289631'),
     410.0, '2026-10-05', '2026-10-06', 'Cemento',
     28.50, 3200.00, 'LIQUIDADO'),
    ((SELECT id_cliente FROM cliente WHERE ruc = '20532987410'),
     410.0, '2026-10-20', '2026-10-21', 'Bloques de concreto',
     24.00, 2900.00, 'LIQUIDADO'),
    ((SELECT id_cliente FROM cliente WHERE ruc = '20451289631'),
     300.0, '2026-11-10', '2026-11-11', 'Cemento en bolsas',
     30.00, 3500.00, 'ENTREGADO'),
    ((SELECT id_cliente FROM cliente WHERE ruc = '20532987410'),
     150.0, '2026-11-25', NULL, 'Estructura prefabricada de bloques',
     32.00, 2400.00, 'PROGRAMADO'),
    ((SELECT id_cliente FROM cliente WHERE ruc = '20451289631'),
     220.0, '2026-12-10', NULL, 'Paneles estructurales',
     22.00, 2100.00, 'PROGRAMADO');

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
