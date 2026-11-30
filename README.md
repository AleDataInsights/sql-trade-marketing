# Análisis de Trade Marketing con SQL Server

Proyecto de análisis de datos en SQL Server que responde **7 preguntas de negocio** sobre ventas, rentabilidad, desempeño de vendedores y cumplimiento en puntos de venta de una empresa de consumo masivo.

> **Datos simulados.** Toda la información de este proyecto (vendedores, productos, ventas y auditorías) es ficticia y fue creada con fines de práctica. Los datos están escritos como `INSERT` fijos, por lo que cualquier persona que ejecute los scripts obtiene exactamente los mismos resultados que se documentan aquí.

## Hallazgos principales

- Se vendieron **$318,1 millones COP** en ventas netas (5.000 ventas, nov-2025 a oct-2026). Los descuentos representan el **3,32%** de las ventas brutas.
- **Despensa** es la categoría que más ingresa y la que más utilidad deja, pero **Bebidas** es la más rentable por peso vendido (31,1% de margen frente a 23,7%).
- **Bebida energizante 250ml** es el único producto que está a la vez entre los 5 de mayor margen porcentual y entre los 5 de mayor utilidad.
- Las ventas dependen de la **temporada**: diciembre es el pico y febrero el mínimo. Octubre de 2026 cerró casi igual que noviembre de 2025 (−0,11%), sin una tendencia de crecimiento.
- En las auditorías, el **material publicitario es el criterio más débil en las seis ciudades**, y **Yopal** es la última en cumplimiento y en utilidad.

## Problema de negocio

Un equipo de Trade Marketing necesita saber qué vende, qué deja ganancia, cómo rinden sus vendedores y si los productos se están exhibiendo bien en las tiendas. Este proyecto responde esas preguntas con consultas SQL, de las más sencillas (`JOIN`, `GROUP BY`) a las más avanzadas (funciones de ventana y `CTE`).

## Modelo de datos

La base `trade_marketing` tiene 4 tablas relacionadas:

| Tabla | Qué guarda | Filas |
|---|---|---|
| `vendedores` | Las personas que venden y visitan los puntos de venta (ciudad, estado, fecha de ingreso) | 24 |
| `productos` | Catálogo con categoría, precio y costo | 30 |
| `ventas` | Cada venta: vendedor, producto, cantidad, medio de pago, descuento (%) y fecha | 5.000 |
| `auditoria_pdv` | Cada visita a un punto de venta (PDV): exhibición, precio correcto, material publicitario y puntaje | 1.500 |

```mermaid
erDiagram
    vendedores ||--o{ ventas : realiza
    productos ||--o{ ventas : "se vende en"
    vendedores ||--o{ auditoria_pdv : visita
    productos ||--o{ auditoria_pdv : "se revisa en"

    vendedores {
        int id_vendedor PK
        varchar nombre
        varchar ciudad
        varchar estado
        date fecha_ingreso
    }
    productos {
        int id_producto PK
        varchar nombre
        varchar categoria
        decimal precio
        decimal costo
    }
    ventas {
        int id_venta PK
        int id_vendedor FK
        int id_producto FK
        int cantidad_vendida
        decimal descuento
        date fecha_venta
    }
    auditoria_pdv {
        int id_auditoria PK
        int id_vendedor FK
        int id_producto FK
        varchar nombre_pdv
        bit producto_exhibido
        int puntaje
    }
```

**Cómo leer algunos campos:**

- `descuento` está en **porcentaje** (0, 5, 10 o 15).
- En `auditoria_pdv`, cada visita revisa tres criterios (`producto_exhibido`, `precio_correcto`, `material_publicitario`, con 1 = sí y 0 = no). El `puntaje` va de **1 a 10** y combina esos tres criterios con una apreciación del auditor, por lo que nunca es 0.
- Las ventas netas se calculan como `precio × cantidad × (1 − descuento / 100)`, y la utilidad como `(precio × (1 − descuento / 100) − costo) × cantidad`.

## Estructura del repositorio

```
sql-trade-marketing/
├── README.md
├── 01_crear_tablas.sql        -- crea la base de datos y las 4 tablas
├── 02_insertar_datos.sql      -- carga los datos simulados
└── 03_analisis/               -- una consulta por cada pregunta de negocio
    ├── 01_ventas_brutas_y_netas.sql
    ├── 02_ventas_por_categoria.sql
    ├── 03_top_5_productos_por_margen.sql
    ├── 04_mejores_vendedores_por_ciudad.sql
    ├── 05_evolucion_ventas_mensual.sql
    ├── 06_cumplimiento_auditorias_por_ciudad.sql
    └── 07_cumplimiento_vs_ventas_por_ciudad.sql
```

## Cómo reproducirlo

1. Instalar **SQL Server** (edición Developer, gratuita) y **SQL Server Management Studio (SSMS)**.
2. En SSMS, abrir y ejecutar `01_crear_tablas.sql`.
3. Abrir y ejecutar `02_insertar_datos.sql` **una sola vez**. Al final muestra el conteo de filas de cada tabla: 24, 30, 5.000 y 1.500. Si se ejecuta de nuevo con datos ya cargados, el script se detiene y avisa; para empezar de cero se vuelve a correr el 01.
4. Ejecutar las consultas de la carpeta `03_analisis` en el orden de su numeración.

## Preguntas de negocio y hallazgos

| # | Pregunta | Técnicas SQL |
|---|---|---|
| 1 | ¿Cuánto vendimos y cuántas ventas hubo? | `JOIN`, `SUM`, `COUNT`, `CAST` |
| 2 | ¿Qué categoría deja más ingresos y cuál más margen? | `GROUP BY`, `ORDER BY` |
| 3 | ¿Cuáles son los 5 productos con mayor margen? | `TOP`, `ORDER BY` |
| 4 | ¿Quiénes son los mejores vendedores de cada ciudad? | `CTE`, `DENSE_RANK`, `PARTITION BY` |
| 5 | ¿Cómo evolucionan las ventas mes a mes? | `CTE`, `LAG`, `NULLIF` |
| 6 | ¿Qué ciudad tiene mejor cumplimiento en las auditorías? | `CASE`, `AVG`, `GROUP BY` |
| 7 | ¿Las ciudades que cumplen más en tienda también venden más? | `CTE`, `RANK`, resúmenes por ciudad |

### 1. Ventas totales

- Hubo **5.000 ventas** entre noviembre de 2025 y octubre de 2026.
- Las **ventas brutas** (precio × cantidad) suman **$329.044.700 COP**.
- Las **ventas netas** (con el descuento aplicado, lo que realmente se cobró) suman **$318.110.760 COP**.
- Los descuentos representan **$10.933.940 COP**, el **3,32%** de las ventas brutas.

*Archivo: `03_analisis/01_ventas_brutas_y_netas.sql`*

### 2. Ventas y margen por categoría

Se usan ventas netas porque reflejan lo que realmente se cobró. El margen es la utilidad dividida entre las ventas netas.

| Categoría | Ventas netas | Utilidad | Margen |
|---|---|---|---|
| Despensa | $85.160.065 | $20.219.165 | 23,7% |
| Aseo | $61.971.545 | $16.412.145 | 26,5% |
| Lácteos | $61.792.330 | $15.219.730 | 24,6% |
| Bebidas | $56.826.270 | $17.667.670 | 31,1% |
| Snacks | $52.360.550 | $16.045.850 | 30,6% |

- **Despensa** es la categoría que más ingresa y la que más utilidad total deja.
- **Bebidas** es la más rentable por cada peso vendido: 31,1% frente a 23,7%.
- Conclusión: vender más no siempre significa ganar más por venta. Bebidas es donde conviene reforzar exhibición y promociones.

*Archivo: `03_analisis/02_ventas_por_categoria.sql`*

### 3. Top 5 de productos por margen

Se comparan dos rankings, porque miden cosas distintas: el **margen porcentual** mide la eficiencia por cada peso vendido, y la **utilidad total** mide cuánto dinero aporta el producto.

| Por margen porcentual | Margen | Por utilidad total | Utilidad |
|---|---|---|---|
| Agua sin gas 600ml | 38,83% | Café molido 250g | $6.980.125 |
| Té frío limón 400ml | 34,36% | Aceite vegetal 1L | $6.366.190 |
| Chicharrón de cerdo 80g | 32,08% | Bebida energizante 250ml | $4.790.225 |
| Bebida energizante 250ml | 31,82% | Leche en polvo 380g | $4.222.900 |
| Papas fritas pollo 150g | 30,91% | Shampoo 400ml | $4.155.450 |

- **Bebida energizante 250ml** es el único producto que aparece en ambos rankings: combina alta rentabilidad y buen aporte en pesos, por lo que es la mejor candidata para impulsar con marketing.

*Archivo: `03_analisis/03_top_5_productos_por_margen.sql`*

### 4. Mejores vendedores por ciudad

Se hace un ranking por utilidad (con descuento aplicado) dentro de cada ciudad, con las unidades vendidas como desempate.

| Ciudad | Mejor vendedor | Utilidad |
|---|---|---|
| Barranquilla | Luis Fernando Barraza Pérez | $4.579.425 |
| Bogotá | Julián David Castro Pardo | $5.507.500 |
| Bucaramanga | Oscar Iván Rueda Ardila | $3.639.755 |
| Cali | Andrés Felipe Cardona Ríos | $5.677.515 |
| Medellín | Mateo Zapata Ospina | $5.579.215 |
| Yopal | Yuliana Rincón Amaya | $3.371.795 |

- Los tres vendedores **inactivos** (uno en Bogotá, uno en Cali y uno en Yopal) quedaron en el puesto 4 de su ciudad. Su última venta fue en marzo de 2026, así que tuvieron menos meses para vender, y compararlos por utilidad acumulada con quienes vendieron hasta octubre es desproporcionado.
- Una comparación más justa mediría la utilidad por mes activo, o se limitaría a los vendedores activos.

*Archivo: `03_analisis/04_mejores_vendedores_por_ciudad.sql`*

### 5. Evolución mensual de las ventas

Se calcula la venta neta de cada mes y su crecimiento porcentual frente al mes anterior con `LAG`. El primer mes (noviembre de 2025) no tiene mes anterior, por lo que su crecimiento aparece como `NULL`.

- **Mayor crecimiento:** marzo de 2026, con +43,68% frente a febrero.
- **Mayor caída:** enero de 2026, con −44,51% frente a diciembre.
- **Pico del año:** diciembre de 2025 ($40.202.270, +36,79%), posiblemente por la temporada de fin de año.
- **Mínimo del año:** febrero de 2026 ($18.555.535).
- **Balance:** noviembre de 2025 vendió $29.390.615 y octubre de 2026 $29.358.760 (−0,11%). El año termina prácticamente igual que empezó: no hay tendencia de crecimiento, solo estacionalidad.
- Recomendación: reforzar promociones y exhibición en febrero, el mes más débil, cuidando el margen.

*Archivo: `03_analisis/05_evolucion_ventas_mensual.sql`*

### 6. Cumplimiento en las auditorías por ciudad

Se mide el porcentaje de visitas que cumplieron **cada criterio** y las que cumplieron **los tres a la vez** (la medida más exigente), además del puntaje promedio.

| Ciudad | Visitas | Puntaje | Exhibido | Precio | Material | Cumple los 3 |
|---|---|---|---|---|---|---|
| Bogotá | 286 | 7,78 | 89,2% | 79,4% | 61,5% | 42,7% |
| Medellín | 306 | 7,59 | 86,3% | 81,0% | 54,9% | 38,2% |
| Cali | 277 | 7,00 | 80,5% | 70,0% | 46,2% | 27,4% |
| Bucaramanga | 197 | 6,90 | 78,7% | 72,1% | 45,7% | 24,9% |
| Barranquilla | 277 | 6,65 | 70,8% | 67,5% | 49,5% | 23,5% |
| Yopal | 157 | 5,89 | 65,6% | 56,7% | 37,6% | 16,6% |

- **Bogotá** tiene el mejor cumplimiento y **Yopal** el peor, en las tres medidas.
- El **material publicitario es el criterio más débil en las seis ciudades**, y en cuatro de ellas está por debajo del 50%.
- Recomendación: empezar el refuerzo por Yopal y revisar si el material publicitario está llegando a las tiendas.

*Archivo: `03_analisis/06_cumplimiento_auditorias_por_ciudad.sql`*

### 7. Cumplimiento frente a ventas

Para evitar duplicar filas, las auditorías y las ventas se resumen por separado (una fila por ciudad) y solo después se unen por la ciudad. Se compara el cumplimiento (visitas que cumplen los tres criterios) con la utilidad de cada ciudad.

| Ciudad | Cumplimiento | Puesto cumplimiento | Utilidad | Puesto utilidad |
|---|---|---|---|---|
| Bogotá | 42,7% | 1 | $16.551.615 | 3 |
| Medellín | 38,2% | 2 | $17.205.850 | 1 |
| Cali | 27,4% | 3 | $16.717.295 | 2 |
| Bucaramanga | 24,9% | 4 | $12.207.690 | 5 |
| Barranquilla | 23,5% | 5 | $14.688.545 | 4 |
| Yopal | 16,6% | 6 | $8.193.565 | 6 |

- Hay relación, pero no es exacta: ninguna ciudad se mueve más de dos puestos entre un ranking y otro, y **Yopal es la última en ambos**.
- Las tres primeras en utilidad están muy cerca entre sí ($16,6 a $17,2 millones) aunque su cumplimiento varía bastante, y Bogotá cumple más pero no vende más.
- Con estos datos solo se puede decir que cumplimiento y utilidad tienden a moverse juntos, no que uno cause al otro.
- Recomendación: empezar el refuerzo en Yopal, donde ambos indicadores son más bajos, y revisar por qué Bogotá cumple más pero no vende más.

*Archivo: `03_analisis/07_cumplimiento_vs_ventas_por_ciudad.sql`*

## Herramientas

SQL Server · SQL Server Management Studio (SSMS) · Git y GitHub (GitHub Desktop)

## Proceso

Trabajé con un modelo de cuatro tablas relacionadas y escribí en SQL Server las consultas del análisis, de menor a mayor complejidad, para responder cada pregunta de negocio. Validé cada resultado contra los datos cargados (por ejemplo, comprobando que las ventas netas fueran menores que las brutas, que la suma de las ventas por ciudad coincidiera con el total y que el conteo de filas fuera el esperado) y corregí errores de fórmula y de formato durante el desarrollo. Los datos son simulados y están escritos como `INSERT` fijos para que los resultados sean reproducibles.

## Mejoras futuras

- Separar los puntos de venta (PDV) en su propia tabla, en lugar de guardar su nombre dentro de `auditoria_pdv`.
- Medir el desempeño de los vendedores por mes activo, para comparar de forma justa a los que dejaron de vender.
- Agregar una tabla de fechas para facilitar el análisis por mes y trimestre.
- Conectar la base a Power BI para construir un tablero con estos resultados.

## Autor

**Diego Pérez** · Ingeniero de Sistemas · Análisis de datos
[LinkedIn](#) · [Correo](#)
