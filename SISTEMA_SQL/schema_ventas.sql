

DROP DATABASE IF EXISTS techstore_sales;
CREATE DATABASE techstore_sales CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE techstore_sales;

-- Tabla: Clientes
-- Descripción: Base de clientes de TechStore
CREATE TABLE Clientes (
    id_cliente INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    telefono VARCHAR(15),
    ciudad VARCHAR(50) NOT NULL,
    fecha_registro DATE DEFAULT (CURRENT_DATE),
    activo BOOLEAN DEFAULT TRUE,
    CONSTRAINT chk_email_cliente CHECK (email LIKE '%@%.%'),
    INDEX idx_email_cliente (email),
    INDEX idx_ciudad_cliente (ciudad),
    INDEX idx_nombre_cliente (nombre)
) ENGINE=InnoDB COMMENT='Clientes registrados en TechStore';

-- Tabla: Sucursales
-- Descripción: Sucursales físicas de TechStore
CREATE TABLE Sucursales (
    id_sucursal INT AUTO_INCREMENT PRIMARY KEY,
    nombre_sucursal VARCHAR(100) NOT NULL,
    ciudad VARCHAR(50) NOT NULL,
    direccion VARCHAR(200),
    telefono VARCHAR(15),
    fecha_apertura DATE,
    activo BOOLEAN DEFAULT TRUE,
    INDEX idx_ciudad_sucursal (ciudad),
    INDEX idx_nombre_sucursal (nombre_sucursal)
) ENGINE=InnoDB COMMENT='Sucursales de TechStore en diferentes ciudades';

-- =====================================================
-- TABLAS TRANSACCIONALES (HECHOS)
-- =====================================================

-- Tabla: Ventas
-- Descripción: Encabezado de transacciones de venta
CREATE TABLE Ventas (
    id_venta INT AUTO_INCREMENT PRIMARY KEY,
    id_cliente INT NOT NULL,
    id_sucursal INT NOT NULL,
    fecha_venta DATETIME DEFAULT CURRENT_TIMESTAMP,
    total_venta DECIMAL(10, 2) DEFAULT 0.00 CHECK (total_venta >= 0),
    estado ENUM('Completada', 'Pendiente', 'Cancelada') DEFAULT 'Completada',
    CONSTRAINT fk_venta_cliente FOREIGN KEY (id_cliente) 
        REFERENCES Clientes(id_cliente)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT fk_venta_sucursal FOREIGN KEY (id_sucursal) 
        REFERENCES Sucursales(id_sucursal)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    INDEX idx_fecha_venta (fecha_venta),
    INDEX idx_cliente_venta (id_cliente),
    INDEX idx_sucursal_venta (id_sucursal),
    INDEX idx_estado_venta (estado)
) ENGINE=InnoDB COMMENT='Encabezado de ventas realizadas';

-- Tabla: Detalle_Ventas
-- Descripción: Líneas de detalle de cada venta
-- IMPORTANTE: sku_producto conecta con MongoDB (productos.sku)
CREATE TABLE Detalle_Ventas (
    id_detalle INT AUTO_INCREMENT PRIMARY KEY,
    id_venta INT NOT NULL,
    sku_producto VARCHAR(50) NOT NULL COMMENT 'Referencia al producto en MongoDB',
    cantidad INT NOT NULL CHECK (cantidad > 0),
    precio_venta_momento DECIMAL(10, 2) NOT NULL CHECK (precio_venta_momento >= 0),
    subtotal DECIMAL(10, 2) GENERATED ALWAYS AS (cantidad * precio_venta_momento) STORED,
    CONSTRAINT fk_detalle_venta FOREIGN KEY (id_venta) 
        REFERENCES Ventas(id_venta)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    INDEX idx_venta_detalle (id_venta),
    INDEX idx_sku_detalle (sku_producto)
) ENGINE=InnoDB COMMENT='Detalle de productos vendidos (conecta con MongoDB via SKU)';

-- =====================================================
-- DATOS INICIALES
-- =====================================================

-- Insertar Clientes
INSERT INTO Clientes (nombre, email, telefono, ciudad) VALUES
('Juan Pérez', 'juan.perez@email.com', '0991234567', 'Quito'),
('María García', 'maria.garcia@email.com', '0987654321', 'Guayaquil'),
('Carlos López', 'carlos.lopez@email.com', '0976543210', 'Cuenca'),
('Ana Martínez', 'ana.martinez@email.com', '0965432109', 'Quito'),
('Luis Rodríguez', 'luis.rodriguez@email.com', '0954321098', 'Guayaquil'),
('Sofía Hernández', 'sofia.hernandez@email.com', '0943210987', 'Ambato'),
('Diego Torres', 'diego.torres@email.com', '0932109876', 'Quito'),
('Carmen Ruiz', 'carmen.ruiz@email.com', '0921098765', 'Guayaquil');

-- Insertar Sucursales
INSERT INTO Sucursales (nombre_sucursal, ciudad, direccion, telefono, fecha_apertura) VALUES
('TechStore Quito Centro', 'Quito', 'Av. Amazonas N21-147', '02-2345678', '2020-01-15'),
('TechStore Guayaquil Mall', 'Guayaquil', 'Mall del Sol Local 234', '04-2567890', '2020-06-20'),
('TechStore Cuenca Histórico', 'Cuenca', 'Calle Bolívar 8-45', '07-2876543', '2021-03-10');

-- Insertar Ventas
INSERT INTO Ventas (id_cliente, id_sucursal, fecha_venta, total_venta, estado) VALUES
(1, 1, '2025-10-15 10:30:00', 1550.00, 'Completada'),
(2, 2, '2025-10-20 14:45:00', 650.00, 'Completada'),
(3, 3, '2025-10-25 09:15:00', 1300.00, 'Completada'),
(4, 1, '2025-10-28 16:20:00', 2400.00, 'Completada'),
(5, 2, '2025-10-29 11:00:00', 1100.00, 'Completada'),
(1, 1, '2025-10-30 09:15:00', 350.00, 'Completada'),
(6, 3, '2025-10-31 15:45:00', 1950.00, 'Completada'),
(7, 1, '2025-11-01 10:00:00', 850.00, 'Pendiente');


INSERT INTO Detalle_Ventas (id_venta, sku_producto, cantidad, precio_venta_momento) VALUES
-- Venta 1: Laptop ThinkPad + Monitor LG
(1, 'LAP-THINKX1', 1, 1200.00),
(1, 'MON-LG29UW', 1, 350.00),
-- Venta 2: Smartphone Samsung
(2, 'SM-A55-128GB', 1, 650.00),
-- Venta 3: Laptop HP + Monitor Samsung
(3, 'LAP-HP-PAVILION', 1, 850.00),
(3, 'MON-SAMSUNG-27', 1, 450.00),
-- Venta 4: 2 Laptops ThinkPad
(4, 'LAP-THINKX1', 2, 1200.00),
-- Venta 5: iPhone 14
(5, 'SM-IPHONE-14', 1, 1100.00),
-- Venta 6: Monitor LG
(6, 'MON-LG29UW', 1, 350.00),
-- Venta 7: Laptop HP + Smartphone Samsung
(7, 'LAP-HP-PAVILION', 1, 850.00),
(7, 'SM-A55-128GB', 1, 650.00),
(7, 'MON-SAMSUNG-27', 1, 450.00),
-- Venta 8: Laptop HP (pendiente)
(8, 'LAP-HP-PAVILION', 1, 850.00);

-- =====================================================
-- VISTAS ANALÍTICAS (Para reportes de BI)
-- =====================================================

-- Vista: Resumen de ventas por sucursal
CREATE VIEW vista_ventas_sucursal AS
SELECT 
    s.id_sucursal,
    s.nombre_sucursal,
    s.ciudad,
    COUNT(v.id_venta) AS num_ventas,
    COALESCE(SUM(v.total_venta), 0) AS ingresos_totales,
    COALESCE(AVG(v.total_venta), 0) AS ticket_promedio,
    COUNT(DISTINCT v.id_cliente) AS clientes_unicos
FROM Sucursales s
LEFT JOIN Ventas v ON s.id_sucursal = v.id_sucursal AND v.estado = 'Completada'
GROUP BY s.id_sucursal, s.nombre_sucursal, s.ciudad
ORDER BY ingresos_totales DESC;

-- Vista: Top clientes por compras
CREATE VIEW vista_top_clientes AS
SELECT 
    cl.id_cliente,
    cl.nombre,
    cl.email,
    cl.ciudad,
    COUNT(v.id_venta) AS num_compras,
    COALESCE(SUM(v.total_venta), 0) AS total_gastado,
    COALESCE(AVG(v.total_venta), 0) AS ticket_promedio,
    MAX(v.fecha_venta) AS ultima_compra
FROM Clientes cl
LEFT JOIN Ventas v ON cl.id_cliente = v.id_cliente AND v.estado = 'Completada'
GROUP BY cl.id_cliente, cl.nombre, cl.email, cl.ciudad
ORDER BY total_gastado DESC;

-- Vista: Resumen de ventas por producto (SKU)
-- NOTA: Para nombre y detalles del producto, se debe consultar MongoDB
CREATE VIEW vista_ventas_sku AS
SELECT 
    dv.sku_producto,
    COUNT(DISTINCT dv.id_venta) AS num_ventas,
    SUM(dv.cantidad) AS unidades_vendidas,
    SUM(dv.subtotal) AS ingresos_totales,
    AVG(dv.precio_venta_momento) AS precio_promedio,
    MIN(dv.precio_venta_momento) AS precio_minimo,
    MAX(dv.precio_venta_momento) AS precio_maximo
FROM Detalle_Ventas dv
INNER JOIN Ventas v ON dv.id_venta = v.id_venta
WHERE v.estado = 'Completada'
GROUP BY dv.sku_producto
ORDER BY ingresos_totales DESC;

-- Vista: Ventas por ciudad (agrupación de sucursales)
CREATE VIEW vista_ventas_ciudad AS
SELECT 
    s.ciudad,
    COUNT(DISTINCT s.id_sucursal) AS num_sucursales,
    COUNT(v.id_venta) AS num_ventas,
    COALESCE(SUM(v.total_venta), 0) AS ingresos_totales,
    COALESCE(AVG(v.total_venta), 0) AS ticket_promedio
FROM Sucursales s
LEFT JOIN Ventas v ON s.id_sucursal = v.id_sucursal AND v.estado = 'Completada'
GROUP BY s.ciudad
ORDER BY ingresos_totales DESC;

-- Vista: Detalle completo de ventas (para auditoría)
CREATE VIEW vista_detalle_ventas_completo AS
SELECT 
    v.id_venta,
    v.fecha_venta,
    v.estado,
    c.nombre AS cliente,
    c.email AS email_cliente,
    c.ciudad AS ciudad_cliente,
    s.nombre_sucursal,
    s.ciudad AS ciudad_sucursal,
    dv.sku_producto,
    dv.cantidad,
    dv.precio_venta_momento,
    dv.subtotal,
    v.total_venta
FROM Ventas v
INNER JOIN Clientes c ON v.id_cliente = c.id_cliente
INNER JOIN Sucursales s ON v.id_sucursal = s.id_sucursal
INNER JOIN Detalle_Ventas dv ON v.id_venta = dv.id_venta
ORDER BY v.fecha_venta DESC, v.id_venta, dv.id_detalle;

-- =====================================================
-- CONSULTAS DE VERIFICACIÓN Y ANÁLISIS
-- =====================================================

-- 1. Productos por categoría (requiere JOIN con MongoDB)
SELECT 'CONSULTA 1: Productos más vendidos (por SKU)' AS Consulta;
SELECT sku_producto, unidades_vendidas, ingresos_totales
FROM vista_ventas_sku
LIMIT 5;

-- 2. Ventas por ciudad (sucursal)
SELECT 'CONSULTA 2: Ventas por ciudad' AS Consulta;
SELECT * FROM vista_ventas_ciudad;

-- 3. Top 3 sucursales
SELECT 'CONSULTA 3: Top 3 sucursales por ingresos' AS Consulta;
SELECT nombre_sucursal, ciudad, num_ventas, ingresos_totales
FROM vista_ventas_sucursal
LIMIT 3;

-- 4. Top 3 clientes
SELECT 'CONSULTA 4: Top 3 clientes' AS Consulta;
SELECT nombre, ciudad, num_compras, total_gastado
FROM vista_top_clientes
LIMIT 3;

-- 5. Ventas del último mes
SELECT 'CONSULTA 5: Ventas de octubre 2025' AS Consulta;
SELECT 
    DATE(fecha_venta) AS fecha,
    COUNT(*) AS num_ventas,
    SUM(total_venta) AS ingresos_dia
FROM Ventas
WHERE fecha_venta >= '2025-10-01' AND fecha_venta < '2025-11-01'
    AND estado = 'Completada'
GROUP BY DATE(fecha_venta)
ORDER BY fecha;

-- 6. Clientes sin compras
SELECT 'CONSULTA 6: Clientes sin compras' AS Consulta;
SELECT nombre, email, ciudad, fecha_registro
FROM Clientes
WHERE id_cliente NOT IN (SELECT DISTINCT id_cliente FROM Ventas)
ORDER BY fecha_registro DESC;

-- 7. Ventas pendientes
SELECT 'CONSULTA 7: Ventas pendientes' AS Consulta;
SELECT 
    v.id_venta,
    c.nombre AS cliente,
    s.nombre_sucursal,
    v.fecha_venta,
    v.total_venta
FROM Ventas v
INNER JOIN Clientes c ON v.id_cliente = c.id_cliente
INNER JOIN Sucursales s ON v.id_sucursal = s.id_sucursal
WHERE v.estado = 'Pendiente'
ORDER BY v.fecha_venta DESC;


DELIMITER //

-- Procedimiento: Validar que un SKU exista antes de insertar
-- NOTA: En producción, esto se valida contra MongoDB desde la aplicación
CREATE PROCEDURE sp_validar_sku_existe(
    IN p_sku VARCHAR(50),
    OUT p_existe BOOLEAN
)
BEGIN
    -- Este es un placeholder
    -- En la aplicación real, se debe verificar contra MongoDB
    SET p_existe = TRUE;
    
    -- Simulación: SKUs válidos conocidos
    IF p_sku IN ('LAP-THINKX1', 'SM-A55-128GB', 'MON-LG29UW', 
                 'LAP-HP-PAVILION', 'SM-IPHONE-14', 'MON-SAMSUNG-27') THEN
        SET p_existe = TRUE;
    ELSE
        SET p_existe = FALSE;
    END IF;
END //

-- Procedimiento: Registrar venta completa
CREATE PROCEDURE sp_registrar_venta(
    IN p_id_cliente INT,
    IN p_id_sucursal INT,
    IN p_sku_producto VARCHAR(50),
    IN p_cantidad INT,
    IN p_precio_venta DECIMAL(10,2),
    OUT p_id_venta_generado INT
)
BEGIN
    DECLARE v_total DECIMAL(10,2);
    
    -- Calcular total
    SET v_total = p_cantidad * p_precio_venta;
    
    -- Insertar encabezado de venta
    INSERT INTO Ventas (id_cliente, id_sucursal, total_venta)
    VALUES (p_id_cliente, p_id_sucursal, v_total);
    
    SET p_id_venta_generado = LAST_INSERT_ID();
    
    -- Insertar detalle
    INSERT INTO Detalle_Ventas (id_venta, sku_producto, cantidad, precio_venta_momento)
    VALUES (p_id_venta_generado, p_sku_producto, p_cantidad, p_precio_venta);
    
END //

DELIMITER ;

-- =====================================================
-- TRIGGERS (Para auditoría)
-- =====================================================

-- Tabla de auditoría
CREATE TABLE Auditoria_Ventas (
    id_auditoria INT AUTO_INCREMENT PRIMARY KEY,
    id_venta INT,
    accion ENUM('INSERT', 'UPDATE', 'DELETE'),
    usuario VARCHAR(100),
    fecha_hora TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    estado_anterior VARCHAR(50),
    estado_nuevo VARCHAR(50),
    total_anterior DECIMAL(10,2),
    total_nuevo DECIMAL(10,2)
) ENGINE=InnoDB;

DELIMITER //

-- Trigger: Auditar cambios en Ventas
CREATE TRIGGER trg_auditoria_ventas_update
AFTER UPDATE ON Ventas
FOR EACH ROW
BEGIN
    INSERT INTO Auditoria_Ventas (id_venta, accion, usuario, estado_anterior, estado_nuevo, total_anterior, total_nuevo)
    VALUES (NEW.id_venta, 'UPDATE', USER(), OLD.estado, NEW.estado, OLD.total_venta, NEW.total_venta);
END //

CREATE TRIGGER trg_auditoria_ventas_delete
AFTER DELETE ON Ventas
FOR EACH ROW
BEGIN
    INSERT INTO Auditoria_Ventas (id_venta, accion, usuario, estado_anterior, total_anterior)
    VALUES (OLD.id_venta, 'DELETE', USER(), OLD.estado, OLD.total_venta);
END //

DELIMITER ;

-- =====================================================
-- ÍNDICES ADICIONALES PARA PERFORMANCE
-- =====================================================

-- Índice compuesto para consultas frecuentes
CREATE INDEX idx_ventas_fecha_estado ON Ventas(fecha_venta, estado);
CREATE INDEX idx_ventas_cliente_fecha ON Ventas(id_cliente, fecha_venta);
CREATE INDEX idx_detalle_sku_venta ON Detalle_Ventas(sku_producto, id_venta);

-- =====================================================
-- COMENTARIOS FINALES
-- =====================================================

/*
NOTAS IMPORTANTES SOBRE LA INTEGRACIÓN CON MONGODB:

1. CONEXIÓN POR SKU:
   - Detalle_Ventas.sku_producto → MongoDB.productos.sku
   - NO hay Foreign Key físico, es una relación lógica
   
2. VALIDACIÓN DE DATOS:
   - La aplicación DEBE validar que el SKU exista en MongoDB antes de insertar
   - Se recomienda usar un caché en memoria para SKUs válidos
   
3. CONSULTAS INTEGRADAS:
   - Para obtener nombre de producto: Consultar MongoDB con el SKU
   - Para obtener especificaciones: Consultar MongoDB
   - Para obtener categoría: Consultar MongoDB (subdocumento)
   
4. EJEMPLO DE QUERY HÍBRIDA (desde aplicación):
   
   -- En SQL (obtener ventas)
   SELECT sku_producto, SUM(cantidad) as total_vendido
   FROM Detalle_Ventas
   GROUP BY sku_producto;
   
   -- En MongoDB (obtener detalles)
   db.productos.find({ 
     sku: { $in: ["LAP-THINKX1", "SM-A55-128GB", ...] } 
   }, { 
     sku: 1, nombre: 1, precio_unitario: 1, categoria: 1 
   });
   
5. CALIDAD DE DATOS:
   - Implementar validación en capa de aplicación
   - Ejecutar jobs periódicos para detectar SKUs huérfanos
   - Mantener logs de errores de integración

6. PRÓXIMO AVANCE (Data Warehouse):
   - Crear dimensión DIM_PRODUCTO consolidando datos de ambas fuentes
   - ETL que extraiga de SQL y MongoDB
   - Tabla de hechos FACT_VENTAS con SKU y métricas agregadas
*/

-- Fin del script
SELECT 'Base de datos techstore_sales creada exitosamente' AS Resultado;
SELECT 'RECUERDA: Los productos están en MongoDB (techstore_inventory.productos)' AS Recordatorio;