-- ============================================================================
-- love4pets-sql-ds — Esquema y generación de datos sintéticos (PostgreSQL)
-- Dominio: Tienda de productos y servicios para mascotas "Love4Pets"
-- Propósito: Portafolio de Data Science / SQL
-- ============================================================================
-- Este script es autocontenido: crea el esquema con restricciones e inserta
-- datos sintéticos con volumen suficiente para pruebas de rendimiento
-- (EXPLAIN ANALYZE, diseño de índices, etc.).
-- Ejecutar en una base de datos PostgreSQL vacía.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. TABLAS DIMENSIONALES
-- ----------------------------------------------------------------------------

-- Departamentos de la empresa
CREATE TABLE departamentos (
    departamento_id SERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    ubicacion VARCHAR(100),
    presupuesto_anual NUMERIC(12,2) CHECK (presupuesto_anual >= 0),
    fecha_creacion DATE NOT NULL DEFAULT CURRENT_DATE
);

-- Proveedores de productos
CREATE TABLE proveedores (
    proveedor_id SERIAL PRIMARY KEY,
    nombre VARCHAR(150) NOT NULL,
    contacto VARCHAR(100),
    telefono VARCHAR(30),
    email VARCHAR(100),
    ciudad VARCHAR(100),
    fecha_alta DATE NOT NULL DEFAULT CURRENT_DATE
);

-- Productos del catálogo
CREATE TABLE productos (
    producto_id SERIAL PRIMARY KEY,
    nombre VARCHAR(150) NOT NULL,
    descripcion TEXT,
    precio_unitario NUMERIC(10,2) NOT NULL CHECK (precio_unitario > 0),
    stock_actual INTEGER NOT NULL DEFAULT 0 CHECK (stock_actual >= 0),
    categoria VARCHAR(50) NOT NULL,
    proveedor_id INTEGER REFERENCES proveedores(proveedor_id),
    fecha_creacion DATE NOT NULL DEFAULT CURRENT_DATE
);

-- Clientes de la tienda
CREATE TABLE clientes (
    cliente_id SERIAL PRIMARY KEY,
    nombre VARCHAR(200) NOT NULL,
    email VARCHAR(200) NOT NULL UNIQUE,
    telefono VARCHAR(30),
    ciudad VARCHAR(100),
    fecha_registro DATE NOT NULL DEFAULT CURRENT_DATE,
    activo BOOLEAN NOT NULL DEFAULT TRUE
);

-- Empleados de la tienda
CREATE TABLE empleados (
    empleado_id SERIAL PRIMARY KEY,
    nombre VARCHAR(200) NOT NULL,
    email VARCHAR(200) NOT NULL UNIQUE,
    telefono VARCHAR(30),
    salario NUMERIC(10,2) NOT NULL CHECK (salario > 0),
    fecha_ingreso DATE NOT NULL DEFAULT CURRENT_DATE,
    departamento_id INTEGER REFERENCES departamentos(departamento_id)
);

-- Mascotas registradas (relacionadas a un cliente)
CREATE TABLE mascotas (
    mascota_id SERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    cliente_id INTEGER NOT NULL REFERENCES clientes(cliente_id),
    especie VARCHAR(50) NOT NULL,
    raza VARCHAR(100),
    fecha_nacimiento DATE,
    peso_kg NUMERIC(5,2) CHECK (peso_kg > 0),
    fecha_registro DATE NOT NULL DEFAULT CURRENT_DATE
);

-- ----------------------------------------------------------------------------
-- 2. TABLAS DE HECHOS / TRANSACCIONALES
-- ----------------------------------------------------------------------------

-- Órdenes / Facturas
CREATE TABLE ordenes (
    orden_id SERIAL PRIMARY KEY,
    cliente_id INTEGER NOT NULL REFERENCES clientes(cliente_id),
    empleado_id INTEGER REFERENCES empleados(empleado_id),
    fecha_orden TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    estado VARCHAR(30) NOT NULL CHECK (
        estado IN ('pendiente', 'pagada', 'enviada', 'entregada', 'cancelada', 'devuelta')
    ),
    total NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (total >= 0),
    metodo_pago VARCHAR(50)
);

-- Detalle de orden (líneas de cada factura)
CREATE TABLE detalle_orden (
    detalle_id SERIAL PRIMARY KEY,
    orden_id INTEGER NOT NULL REFERENCES ordenes(orden_id),
    producto_id INTEGER NOT NULL REFERENCES productos(producto_id),
    cantidad INTEGER NOT NULL CHECK (cantidad > 0),
    precio_unitario NUMERIC(10,2) NOT NULL CHECK (precio_unitario > 0),
    descuento NUMERIC(5,2) DEFAULT 0 CHECK (descuento >= 0),
    subtotal NUMERIC(12,2) NOT NULL DEFAULT 0
);

-- Suministros de proveedores a productos
CREATE TABLE suministros (
    suministro_id SERIAL PRIMARY KEY,
    proveedor_id INTEGER NOT NULL REFERENCES proveedores(proveedor_id),
    producto_id INTEGER NOT NULL REFERENCES productos(producto_id),
    cantidad INTEGER NOT NULL CHECK (cantidad > 0),
    precio_unitario NUMERIC(10,2) NOT NULL CHECK (precio_unitario > 0),
    fecha_suministro DATE NOT NULL DEFAULT CURRENT_DATE,
    total NUMERIC(12,2) NOT NULL DEFAULT 0
);

-- ----------------------------------------------------------------------------
-- 3. ÍNDICES PARA RENDIMIENTO (se crearán antes de cargar datos masivos)
-- ----------------------------------------------------------------------------
-- Nota: estos índices se crean antes del seed para que el optimizador los
-- considere desde el inicio. En el notebook 03 se comparará EXPLAIN antes/después.

CREATE INDEX idx_ordenes_cliente_id ON ordenes(cliente_id);
CREATE INDEX idx_ordenes_fecha_orden ON ordenes(fecha_orden);
CREATE INDEX idx_ordenes_estado ON ordenes(estado);
CREATE INDEX idx_detalle_orden_orden_id ON detalle_orden(orden_id);
CREATE INDEX idx_detalle_orden_producto_id ON detalle_orden(producto_id);
CREATE INDEX idx_mascotas_cliente_id ON mascotas(cliente_id);
CREATE INDEX idx_mascotas_especie ON mascotas(especie);
CREATE INDEX idx_empleados_departamento_id ON empleados(departamento_id);
CREATE INDEX idx_productos_categoria ON productos(categoria);
CREATE INDEX idx_suministros_producto_id ON suministros(producto_id);
CREATE INDEX idx_suministros_fecha ON suministros(fecha_suministro);

-- Índice compuesto para consultas frecuentes de ventas por cliente y mes
CREATE INDEX idx_ordenes_cliente_fecha ON ordenes(cliente_id, fecha_orden);

-- Índice parcial: solo órdenes activas (no canceladas ni devueltas)
CREATE INDEX idx_ordenes_activas ON ordenes(cliente_id, fecha_orden)
    WHERE estado NOT IN ('cancelada', 'devuelta');

-- ----------------------------------------------------------------------------
-- 4. GENERACIÓN DE DATOS SINTÉTICOS
-- ----------------------------------------------------------------------------
-- Volúmenes objetivos para pruebas de rendimiento reales:
--   departamentos:      10
--   proveedores:         50
--   productos:        1,000
--   clientes:         50,000
--   empleados:         2,000
--   mascotas:        100,000
--   ordenes:         200,000
--   detalle_orden:   800,000
--   suministros:      50,000

-- 4.1 Departamentos (10 filas)
INSERT INTO departamentos (nombre, ubicacion, presupuesto_anual)
SELECT
    d.nombre,
    d.ubicacion,
    d.presupuesto_anual
FROM (VALUES
    ('Ventas', 'Madrid', 150000.00),
    ('Marketing', 'Barcelona', 80000.00),
    ('Logística', 'Valencia', 60000.00),
    ('Atención al Cliente', 'Sevilla', 45000.00),
    ('Veterinaria', 'Málaga', 90000.00),
    ('Compras', 'Bilbao', 70000.00),
    ('IT', 'Madrid', 110000.00),
    ('Recursos Humanos', 'Madrid', 50000.00),
    ('Finanzas', 'Madrid', 95000.00),
    ('Operaciones', 'Zaragoza', 85000.00)
) AS d(nombre, ubicacion, presupuesto_anual);

-- 4.2 Proveedores (50 filas)
INSERT INTO proveedores (nombre, contacto, telefono, email, ciudad)
SELECT
    'Proveedor ' || gs,
    'Contacto ' || gs,
    '6' || lpad(gs::text, 8, '0'),
    'contacto' || gs || '@proveedor.es',
    (ARRAY['Madrid', 'Barcelona', 'Valencia', 'Sevilla', 'Málaga', 'Bilbao', 'Zaragoza', 'Alicante'])[1 + (gs % 8)]
FROM generate_series(1, 50) AS gs;

-- 4.3 Productos (1,000 filas)
INSERT INTO productos (nombre, descripcion, precio_unitario, stock_actual, categoria, proveedor_id)
SELECT
    'Producto ' || gs,
    'Descripción del producto ' || gs || ' para mascotas de alta calidad.',
    round((random() * 90 + 5)::numeric, 2),
    floor(random() * 500)::integer,
    (ARRAY['Alimento', 'Juguetes', 'Accesorios', 'Higiene', 'Veterinaria', 'Ropa', 'Camas', 'Transportines'])[1 + (gs % 8)],
    1 + (gs % 50)
FROM generate_series(1, 1000) AS gs;

-- 4.4 Clientes (50,000 filas)
INSERT INTO clientes (nombre, email, telefono, ciudad, fecha_registro, activo)
SELECT
    'Cliente ' || gs,
    'cliente' || gs || '@email.com',
    '6' || lpad(gs::text, 8, '0'),
    (ARRAY['Madrid', 'Barcelona', 'Valencia', 'Sevilla', 'Málaga', 'Bilbao', 'Zaragoza', 'Alicante', 'Murcia', 'Palma'])[1 + (gs % 10)],
    (DATE '2020-01-01' + floor(random() * 1800)::integer),
    (random() > 0.05)
FROM generate_series(1, 50000) AS gs;

-- 4.5 Empleados (2,000 filas)
INSERT INTO empleados (nombre, email, telefono, salario, fecha_ingreso, departamento_id)
SELECT
    'Empleado ' || gs,
    'empleado' || gs || '@love4pets.es',
    '6' || lpad(gs::text, 8, '0'),
    round((random() * 1500 + 1000)::numeric, 2),
    (DATE '2018-01-01' + floor(random() * 1800)::integer),
    1 + (gs % 10)
FROM generate_series(1, 2000) AS gs;

-- 4.6 Mascotas (100,000 filas)
INSERT INTO mascotas (nombre, cliente_id, especie, raza, fecha_nacimiento, peso_kg, fecha_registro)
SELECT
    'Mascota ' || gs,
    1 + (gs % 50000),
    (ARRAY['Perro', 'Gato', 'Conejo', 'Pájaro', 'Hámster', 'Tortuga', 'Pez'])[1 + (gs % 7)],
    (ARRAY['Mestizo', 'Labrador', 'Pastor Alemán', 'Siamés', 'Persa', 'Cobayo', 'Canario'])[1 + (gs % 7)],
    (DATE '2018-01-01' + floor(random() * 2500)::integer),
    round((random() * 30 + 1)::numeric, 2),
    (DATE '2020-01-01' + floor(random() * 1500)::integer)
FROM generate_series(1, 100000) AS gs;

-- 4.7 Órdenes (200,000 filas)
INSERT INTO ordenes (cliente_id, empleado_id, fecha_orden, estado, total, metodo_pago)
SELECT
    1 + (gs % 50000),
    1 + (gs % 2000),
    (TIMESTAMP '2020-01-01 00:00:00' + (random() * (TIMESTAMP '2024-12-31 23:59:59' - TIMESTAMP '2020-01-01 00:00:00'))),
    (ARRAY['pendiente', 'pagada', 'enviada', 'entregada', 'cancelada', 'devuelta'])[1 + (gs % 6)],
    round((random() * 500 + 10)::numeric, 2),
    (ARRAY['tarjeta', 'efectivo', 'transferencia', 'paypal', 'bizum'])[1 + (gs % 5)]
FROM generate_series(1, 200000) AS gs;

-- 4.8 Detalle de orden (800,000 filas)
-- Cada orden tiene entre 1 y 8 líneas de detalle
INSERT INTO detalle_orden (orden_id, producto_id, cantidad, precio_unitario, descuento, subtotal)
SELECT
    o.orden_id,
    1 + (random() * 1000)::integer,
    floor(random() * 5 + 1)::integer,
    round((random() * 100 + 5)::numeric, 2),
    round((random() * 20)::numeric, 2),
    round((random() * 100 + 5)::numeric, 2) * floor(random() * 5 + 1)
FROM ordenes o
CROSS JOIN LATERAL generate_series(1, 1 + floor(random() * 7)::integer);

-- 4.9 Suministros (50,000 filas)
INSERT INTO suministros (proveedor_id, producto_id, cantidad, precio_unitario, fecha_suministro, total)
SELECT
    1 + (gs % 50),
    1 + (gs % 1000),
    floor(random() * 100 + 1)::integer,
    round((random() * 50 + 5)::numeric, 2),
    (DATE '2020-01-01' + floor(random() * 1500)::integer),
    round((random() * 5000 + 100)::numeric, 2)
FROM generate_series(1, 50000) AS gs;

-- ----------------------------------------------------------------------------
-- 5. ACTUALIZAR TOTALES DE ÓRDENES (basados en detalle_orden)
-- ----------------------------------------------------------------------------
UPDATE ordenes o
SET total = COALESCE(sub.total, 0)
FROM (
    SELECT orden_id, SUM(subtotal) AS total_suma
    FROM detalle_orden
    GROUP BY orden_id
) AS sub
WHERE o.orden_id = sub.orden_id;

-- Órdenes sin detalle quedan en 0 (ya es el default)
UPDATE ordenes
SET total = 0
WHERE total IS NULL;

-- ----------------------------------------------------------------------------
-- 6. VERIFICACIÓN RÁPIDA DE VOLUMENES
-- ----------------------------------------------------------------------------
SELECT 'departamentos' AS tabla, count(*) AS filas FROM departamentos
UNION ALL SELECT 'proveedores', count(*) FROM proveedores
UNION ALL SELECT 'productos', count(*) FROM productos
UNION ALL SELECT 'clientes', count(*) FROM clientes
UNION ALL SELECT 'empleados', count(*) FROM empleados
UNION ALL SELECT 'mascotas', count(*) FROM mascotas
UNION ALL SELECT 'ordenes', count(*) FROM ordenes
UNION ALL SELECT 'detalle_orden', count(*) FROM detalle_orden
UNION ALL SELECT 'suministros', count(*) FROM suministros
ORDER BY tabla;

-- ============================================================================
-- Fin de schema_and_seed.sql
-- ============================================================================