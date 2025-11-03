# INFORME - Avance 1: Modelado de Sistemas Operacionales (OLTP)

**Proyecto:** Solución de Business Intelligence para "TechStore"  
**Estudiante:** Carlos Calapucha  
**Asignatura:** Modelado Avanzado de Base de Datos  
**Docente:** Ing. Paulo Galarza, Mgtr.  
**Fecha:** 2 de noviembre, 2025  
**NRC:** 30765

---

## 1. INTRODUCCIÓN

### 1.1 Contexto del Proyecto

TechStore es una cadena minorista de tecnología que ha experimentado un crecimiento acelerado en los últimos años. Sin embargo, este crecimiento ha traído consigo un desafío fundamental: la fragmentación de sus datos operacionales.

Actualmente, la empresa maneja dos sistemas de almacenamiento independientes:

- **MongoDB (NoSQL)**: Almacena el catálogo de productos con especificaciones técnicas flexibles
- **MySQL (SQL)**: Gestiona las transacciones de ventas, clientes y sucursales

Esta arquitectura dual, aunque técnicamente sólida, ha generado silos de información que impiden a la gerencia tomar decisiones estratégicas basadas en datos. Preguntas fundamentales del negocio como:

- ¿Cuál es nuestro producto más vendido en la sucursal de Quito?
- ¿Cómo ha sido la tendencia de ventas de la categoría "Smartphones" en el último trimestre?
- ¿Qué proveedor genera mayores ingresos por ciudad?

No pueden responderse sin integrar ambas fuentes de datos.

### 1.2 Objetivo del Avance 1

Este primer avance se centra en documentar, analizar y validar los sistemas operacionales fuente (OLTP) que alimentarán el futuro Data Mart de Ventas. Los objetivos específicos son:

1. Comprender la arquitectura dual SQL/NoSQL y justificar técnicamente su elección
2. Diseñar robustamente los modelos de datos en ambos sistemas
3. Identificar problemas de calidad de datos que podrían afectar el análisis de BI
4. Establecer la conexión lógica entre ambos sistemas mediante el campo `sku`

La calidad del análisis de Business Intelligence depende enteramente de la calidad de los datos de origen que estamos modelando en esta unidad.

---

## 2. JUSTIFICACIÓN DEL MODELO DUAL (SQL + NoSQL)

### 2.1 Análisis Comparativo por Criterio

| Criterio                     | Solución SQL (MySQL)                                                                                                                                                          | Solución NoSQL (MongoDB)                                                                                                       | Decisión para TechStore                                                                                                                                                                               |
| ---------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Flexibilidad de Esquema**  | Rígido. Cada tipo de producto requeriría tablas separadas (especificaciones_laptop, especificaciones_smartphone, especificaciones_monitor) o columnas con muchos valores NULL | Flexible. Cada producto tiene su propio subdocumento especificaciones con atributos personalizados sin afectar otros productos | **MongoDB para productos**: Las laptops necesitan campos como procesador y ram, mientras que los smartphones requieren camara y bateria. MongoDB permite esta heterogeneidad sin rediseño del esquema |
| **Integridad Transaccional** | ACID completo. Foreign Keys garantizan que cada venta esté asociada a un cliente y sucursal válidos. Rollback automático en caso de error                                     | ACID limitado a nivel de documento individual. No hay garantías entre colecciones diferentes                                   | **MySQL para ventas**: Las transacciones monetarias no pueden perderse. Se requiere consistencia absoluta entre Ventas, Detalle_Ventas, Clientes y Sucursales                                         |
| **Modelo de Datos**          | Normalizado (3FN). Requiere múltiples tablas relacionadas: Productos, Categorias, Proveedores, Especificaciones por tipo                                                      | Desnormalizado. Una sola colección productos con subdocumentos anidados para categoria, proveedor y especificaciones           | **MongoDB para productos**: Reduce complejidad y elimina JOINs innecesarios para consultas de catálogo. Todo está en un solo documento                                                                |
| **Consultas Relacionales**   | Natural. SQL fue diseñado para JOINs complejos. Ideal para reportes que cruzan múltiples dimensiones (ventas por cliente, sucursal, fecha)                                    | Complejo. Los JOINs con lookup son menos eficientes. El modelo documental no fue diseñado para análisis relacional intensivo   | **MySQL para ventas**: Los reportes de BI requieren cruzar Clientes, Sucursales, Ventas y Productos constantemente. SQL es superior para esto                                                         |
| **Performance en Lecturas**  | Requiere múltiples JOINs. Para obtener un producto con su categoría, proveedor y especificaciones se necesitan 3-4 JOINs                                                      | Una sola operación. findOne devuelve TODO en una consulta                                                                      | **MongoDB para productos**: El catálogo se consulta miles de veces al día desde la web y app móvil. La velocidad es crítica                                                                           |
| **Escalabilidad**            | Vertical. Aumentar capacidad requiere servidores más potentes. Sharding complejo en MySQL                                                                                     | Horizontal. MongoDB distribuye datos entre nodos fácilmente. Diseñado para sharding                                            | **MongoDB para productos**: El catálogo puede crecer a millones de productos. MongoDB escala mejor en la nube                                                                                         |
| **Auditoría y Compliance**   | Triggers, constraints, logs de transacciones. Estándar en sistemas financieros                                                                                                | Requiere implementación manual. No hay triggers nativos                                                                        | **MySQL para ventas**: Las ventas deben ser auditables. Se necesitan registros de quién, cuándo y qué cambió                                                                                          |

### 2.2 Decisión Final: Arquitectura Híbrida

**Para el Catálogo de Productos (MongoDB):**

- Esquema flexible para diferentes tipos de productos
- Alto rendimiento en lecturas sin JOINs
- Fácil de escalar horizontalmente
- Subdocumentos para categoria, proveedor y especificaciones

**Para Transacciones de Ventas (MySQL):**

- Integridad transaccional ACID
- Consultas relacionales complejas para reportes de BI
- Foreign Keys garantizan consistencia
- Herramientas maduras de auditoría y backup

**Conexión entre ambos sistemas:**

- El campo `sku` actúa como clave de integración
- `Detalle_Ventas.sku_producto` (SQL) se relaciona con `productos.sku` (MongoDB)
- Relación lógica (no física), lo que permite independencia y escalabilidad

---

## 3. DISEÑO DE LOS MODELOS DE DATOS

### 3.1 Modelo NoSQL (MongoDB) - Catálogo de Productos

#### 3.1.1 Estructura del Documento

```
Documento: productos
├── sku (string, único) - CLAVE DE INTEGRACIÓN
├── nombre (string)
├── precio_unitario (number)
├── stock (number)
├── tipo_producto (enum: Laptop | Smartphone | Monitor | Accesorio)
├── fecha_creacion (date)
├── activo (boolean)
├── categoria (subdocumento)
│   └── nombre_categoria (string)
├── proveedor (subdocumento)
│   ├── nombre_proveedor (string)
│   ├── telefono (string)
│   ├── email (string)
│   └── direccion (string)
└── especificaciones (subdocumento flexible)
    ├── [Laptop]: procesador, ram, almacenamiento, pantalla
    ├── [Smartphone]: camara, bateria, sistema_operativo
    └── [Monitor]: resolucion, tasa_refresco, puertos
```

#### 3.1.2 Ejemplos por Tipo de Producto

**Laptop:**

```json
{
  "sku": "LAP-THINKX1",
  "nombre": "Laptop Lenovo ThinkPad X1 Carbon",
  "precio_unitario": 1200,
  "stock": 8,
  "tipo_producto": "Laptop",
  "categoria": { "nombre_categoria": "Computadoras" },
  "proveedor": {
    "nombre_proveedor": "Tech Supplier S.A.",
    "telefono": "0999999999",
    "email": "ventas@techsupplier.com",
    "direccion": "Av. Central 123, Quito"
  },
  "especificaciones": {
    "marca": "Lenovo",
    "procesador": "Intel Core i7",
    "ram": "16 GB",
    "almacenamiento": "512 GB SSD",
    "pantalla": "14 pulgadas FHD"
  }
}
```

**Smartphone:**

```json
{
  "sku": "SM-A55-128GB",
  "nombre": "Smartphone Samsung Galaxy A55",
  "precio_unitario": 650,
  "stock": 15,
  "tipo_producto": "Smartphone",
  "categoria": { "nombre_categoria": "Celulares" },
  "proveedor": {
    "nombre_proveedor": "MobileCorp",
    "telefono": "0987654321",
    "email": "contacto@mobilecorp.com"
  },
  "especificaciones": {
    "marca": "Samsung",
    "camara": "64 MP",
    "bateria": "5000 mAh",
    "sistema_operativo": "Android 14"
  }
}
```

#### 3.1.3 Ventajas del Modelo Documental

1. Un solo documento contiene toda la información del producto
2. No se necesitan JOINs para obtener categoría, proveedor o especificaciones
3. Flexibilidad por tipo de producto sin afectar la estructura general
4. Actualizaciones atómicas de precio, stock o especificaciones
5. Performance óptimo para consultas del catálogo web

### 3.2 Modelo Relacional (MySQL) - Transacciones de Ventas

#### 3.2.1 Diagrama Entidad-Relación

![Modelo Relacional TechStore](../SISTEMA_SQL/modelo_relacional_ventas.png)
_Figura 1: Diagrama Entidad-Relación del sistema transaccional de ventas_

El modelo relacional cuenta con las siguientes entidades principales:

**Clientes**

- id_cliente (PK)
- nombre
- email (UNIQUE, validado)
- telefono
- ciudad
- fecha_registro
- activo

**Sucursales**

- id_sucursal (PK)
- nombre_sucursal
- ciudad
- direccion
- telefono
- fecha_apertura
- activo

**Ventas**

- id_venta (PK)
- id_cliente (FK a Clientes)
- id_sucursal (FK a Sucursales)
- fecha_venta
- total_venta
- estado (Completada | Pendiente | Cancelada)

**Detalle_Ventas**

- id_detalle (PK)
- id_venta (FK a Ventas)
- sku_producto (conecta con MongoDB)
- cantidad
- precio_venta_momento
- subtotal (calculado)

#### 3.2.2 Relaciones del Modelo

```
Clientes (1) ---- (N) Ventas
   Un cliente puede tener muchas ventas

Sucursales (1) ---- (N) Ventas
   Una sucursal procesa muchas ventas

Ventas (1) ---- (N) Detalle_Ventas
   Una venta tiene múltiples líneas de productos

Detalle_Ventas.sku_producto <---> MongoDB.productos.sku
   Relación LÓGICA (no física) con el catálogo
```

#### 3.2.3 Características Clave

**Integridad Referencial:**

- Foreign Keys aseguran que no existan ventas sin cliente o sucursal
- ON DELETE RESTRICT previene eliminación accidental de registros con dependencias
- ON UPDATE CASCADE propaga cambios automáticamente

**Validaciones:**

- Email debe contener @ y punto
- Cantidades y precios deben ser mayores a cero
- Stock no puede ser negativo

**Columnas Calculadas:**

- subtotal en Detalle_Ventas se calcula automáticamente (cantidad x precio_venta_momento)
- Garantiza consistencia sin necesidad de triggers

**Índices Estratégicos:**

- fecha_venta para consultas temporales
- email y ciudad de clientes para segmentación
- sku_producto para búsquedas rápidas

---

## 4. ANÁLISIS DE CALIDAD DE DATOS

### 4.1 Problema 1: SKU Huérfano (Referencia Rota entre Sistemas)

#### Descripción del Problema

Un registro en Detalle_Ventas (MySQL) contiene un sku_producto que no existe en la colección productos de MongoDB.

#### Escenario Real

```sql
-- En MySQL se registra una venta:
INSERT INTO Detalle_Ventas (id_venta, sku_producto, cantidad, precio_venta_momento)
VALUES (15, 'LAP-DELL-INSPIRON', 1, 950.00);

-- Pero en MongoDB no existe ese SKU
db.productos.findOne({ sku: "LAP-DELL-INSPIRON" })
-- Resultado: null
```

#### Causas Posibles

1. Error humano al escribir el SKU en el punto de venta
2. Producto descontinuado eliminado de MongoDB pero con ventas históricas
3. Falla en la sincronización entre sistemas
4. Falta de validación en la aplicación antes de insertar

#### Impacto en el Negocio

- **Reportes de BI:** No se puede mostrar el nombre del producto vendido. Los reportes de "Productos más vendidos" estarán incompletos
- **Análisis de categorías:** Imposible clasificar la venta por categoría o tipo de producto
- **Control de inventario:** No se puede descontar stock del producto vendido
- **Facturación:** La factura no puede incluir especificaciones técnicas del producto
- **Servicio al cliente:** Dificulta procesar devoluciones o garantías

#### Soluciones Propuestas

**Solución 1: Validación en Capa de Aplicación (Preventiva)**

```python
# Pseudocódigo
def registrar_venta(sku, cantidad, precio):
    # Verificar que el SKU exista en MongoDB
    producto = mongo_db.productos.find_one({"sku": sku})

    if not producto:
        raise ValueError(f"SKU '{sku}' no existe en el catálogo")

    # Verificar que haya stock suficiente
    if producto['stock'] < cantidad:
        raise ValueError(f"Stock insuficiente para '{sku}'")

    # Insertar en MySQL solo si pasa las validaciones
    sql_cursor.execute(
        "INSERT INTO Detalle_Ventas VALUES (%s, %s, %s)",
        (sku, cantidad, precio)
    )

    # Actualizar stock en MongoDB
    mongo_db.productos.update_one(
        {"sku": sku},
        {"$inc": {"stock": -cantidad}}
    )
```

**Solución 2: Job de Reconciliación (Detectiva)**

Ejecutar un proceso diario a las 2:00 AM que:

1. Obtiene todos los SKUs únicos vendidos en el último mes desde MySQL
2. Verifica cada uno en MongoDB
3. Registra y alerta sobre SKUs huérfanos encontrados
4. Genera reporte para el equipo de datos

**Solución 3: Caché de SKUs Válidos (Performance + Validación)**

Implementar un caché en memoria (por ejemplo con Redis) que:

- Almacena los SKUs válidos con TTL de 1 hora
- Valida rápidamente antes de insertar en MySQL
- Reduce la carga en MongoDB
- Refresca automáticamente cuando expira

### 4.2 Problema 2: Duplicación de SKU en MongoDB

#### Descripción del Problema

Sin un índice único en el campo sku, podrían insertarse dos o más productos con el mismo código SKU en MongoDB, generando ambigüedad en el catálogo.

#### Escenario Real

```javascript
// Sin índice único, esto sería posible:
db.productos.insertOne({
  sku: "LAP-THINKX1",
  nombre: "Laptop Lenovo ThinkPad X1 Carbon",
  precio_unitario: 1200,
  stock: 8,
});

db.productos.insertOne({
  sku: "LAP-THINKX1", // DUPLICADO
  nombre: "Laptop Lenovo ThinkPad X1 Carbon Gen 2",
  precio_unitario: 1350,
  stock: 5,
});

// Ahora hay dos productos con el mismo SKU
db.productos.find({ sku: "LAP-THINKX1" }).count();
// Resultado: 2
```

#### Causas Posibles

1. Error durante migración de datos desde otro sistema
2. Concurrencia: dos usuarios insertan el mismo producto simultáneamente
3. Falta de validación en la aplicación
4. Copiar y pegar documentos sin cambiar el SKU

#### Impacto en el Negocio

- **Gestión de inventario:** Ambigüedad sobre el stock real del producto
- **Integración con SQL:** Cuando una venta consulta el SKU, no se sabe qué producto devolver
- **Reportes de ventas:** Los ingresos se contarán duplicados o se perderá información
- **Catálogo web:** El producto aparece dos veces con precios diferentes
- **Compras y reabastecimiento:** Órdenes incorrectas a proveedores

#### Solución Implementada

**Índice Único en SKU (Preventiva)**

```javascript
// Implementado en operaciones_productos.mongodb
db.productos.createIndex({ sku: 1 }, { unique: true });

// MongoDB ahora rechaza duplicados automáticamente:
db.productos.insertOne({
  sku: "LAP-THINKX1",
  nombre: "Intento de duplicado",
});
// Error: E11000 duplicate key error
```

**Beneficios:**

- Prevención a nivel de base de datos (no depende de la aplicación)
- El índice también acelera las búsquedas por SKU
- Integridad garantizada incluso con múltiples aplicaciones

**Script de Detección de Duplicados Pre-Existentes:**

```javascript
// Detectar duplicados antes de crear el índice
db.productos.aggregate([
  {
    $group: {
      _id: "$sku",
      count: { $sum: 1 },
      ids: { $push: "$_id" },
      nombres: { $push: "$nombre" },
    },
  },
  { $match: { count: { $gt: 1 } } },
  { $sort: { count: -1 } },
]);
```

### 4.3 Problema 3: Email Mal Formado en Clientes

#### Descripción del Problema

El campo email en la tabla Clientes (MySQL) podría contener valores inválidos, nulos o mal formateados, afectando la comunicación y las campañas de marketing.

#### Casos Problemáticos

```sql
-- Casos de datos sucios:

-- Email NULL
INSERT INTO Clientes (nombre, email, ciudad)
VALUES ('Juan Pérez', NULL, 'Quito');

-- Sin dominio
INSERT INTO Clientes (nombre, email, ciudad)
VALUES ('María García', 'maria@', 'Guayaquil');

-- Sin arroba
INSERT INTO Clientes (nombre, email, ciudad)
VALUES ('Carlos López', 'carlos.gmail.com', 'Cuenca');

-- Doble arroba
INSERT INTO Clientes (nombre, email, ciudad)
VALUES ('Ana Martínez', 'ana@@email.com', 'Ambato');

-- Con espacios
INSERT INTO Clientes (nombre, email, ciudad)
VALUES ('Luis Rodríguez', 'luis rodriguez@email.com', 'Loja');
```

#### Impacto en el Negocio

- **Marketing digital:** Emails de campañas rebotan, aumenta la tasa de bounce, riesgo de blacklist del dominio
- **Notificaciones transaccionales:** Clientes no reciben confirmación de compra, facturas electrónicas, códigos de seguimiento
- **Servicio al cliente:** Imposible contactar al cliente para resolver problemas
- **Análisis de clientes:** Segmentación incorrecta, métricas de engagement distorsionadas
- **Cumplimiento legal:** Facturación electrónica requiere email válido según normativa del SRI en Ecuador

#### Solución Implementada

**Constraint CHECK en MySQL (Preventiva)**

```sql
-- Implementado en schema_ventas.sql
CREATE TABLE Clientes (
    id_cliente INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    telefono VARCHAR(15),
    ciudad VARCHAR(50) NOT NULL,
    CONSTRAINT chk_email_cliente CHECK (email LIKE '%@%.%'),
    INDEX idx_email_cliente (email)
);

-- Prueba:
INSERT INTO Clientes (nombre, email, ciudad)
VALUES ('Test', 'invalido', 'Quito');
-- Error: Check constraint 'chk_email_cliente' is violated
```

**Validación con REGEX más estricta (Recomendada):**

```sql
ALTER TABLE Clientes
ADD CONSTRAINT chk_email_cliente CHECK (
    email REGEXP '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Z|a-z]{2,}$'
);
```

Esta expresión regular valida:

- Usuario: letras, números, puntos, guiones
- Arroba obligatoria
- Dominio: letras, números, puntos, guiones
- Punto literal
- Extensión: mínimo 2 letras (.ec, .com, .org)

**Validación en Capa de Aplicación:**

Implementar validación en el frontend y backend:

- Frontend: Validación inmediata para mejor experiencia de usuario
- Backend: Validación antes de insertar en la base de datos
- Opción de verificación por correo electrónico con código de activación

---

## 5. CONCLUSIONES

1. El uso de MongoDB para el catálogo de productos permite simplificar drásticamente el modelo de datos, eliminando la necesidad de múltiples tablas y relaciones propias del modelo relacional. Toda la información relevante de un producto (categoría, proveedor y especificaciones técnicas) se almacena en un único documento, reduciendo la complejidad del diseño y las operaciones de consulta.

2. MySQL es la opción correcta para las transacciones de ventas debido a su soporte completo de ACID, integridad referencial mediante Foreign Keys, y capacidad nativa para consultas analíticas complejas que requieren JOINs entre múltiples tablas. Estas características son fundamentales para garantizar la consistencia de los datos financieros.

3. La arquitectura híbrida SQL/NoSQL, aunque introduce cierta complejidad operacional, ofrece lo mejor de ambos mundos: flexibilidad y performance para el catálogo de productos, junto con consistencia y capacidad analítica para las transacciones de ventas. La clave de integración mediante el campo sku permite mantener ambos sistemas independientes mientras se preserva la relación lógica entre ellos.

4. Los tres problemas de calidad de datos identificados (SKU huérfano, duplicación de SKU, email mal formado) representan riesgos reales que deben mitigarse mediante una combinación de validaciones a nivel de base de datos (constraints, índices únicos) y controles en la capa de aplicación. La implementación de estas soluciones es fundamental para garantizar la calidad de los datos que alimentarán el futuro Data Mart de Ventas.

5. El anidamiento de subdocumentos en MongoDB mejora el rendimiento y la claridad del sistema, ya que las lecturas se realizan sobre un único documento sin depender de operaciones JOIN. Este enfoque es especialmente eficiente para catálogos donde cada tipo de producto posee atributos diferentes.

6. Aunque MongoDB ofrece gran flexibilidad en el esquema, el uso de validadores JSON Schema y la implementación de índices únicos son fundamentales para mantener la integridad de los datos en el tiempo. La flexibilidad sin control puede llevar a inconsistencias que afectarían la calidad del análisis de Business Intelligence.

## 6. REFERENCIAS

- MongoDB. (s.f.). Documentación oficial de MongoDB. https://docs.mongodb.com/
- MySQL. (s.f.). MySQL Reference Manual. https://dev.mysql.com/doc/
- Galarza, P. (2025). Material de clase - Modelado Avanzado de Base de Datos. Universidad de las Fuerzas Armadas ESPE.
