-- RILAKKUMA TRANSPORTE - PostgreSQL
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
