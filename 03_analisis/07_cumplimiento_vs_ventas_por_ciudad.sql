USE trade_marketing;
GO

-- ¿Las ciudades que cumplen más en tienda también venden más?

WITH CumplimientoPorCiudad AS(
	SELECT
		ciudad,
		COUNT(*) AS total_visitas,
		CAST(AVG(CAST(puntaje AS DECIMAL(10,2))) AS DECIMAL(10,2)) AS puntaje_promedio,
		CAST(100.0 * SUM(CASE WHEN producto_exhibido = 1 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(10,1)) AS pct_exhibicion,
		CAST(100.0 * SUM(CASE WHEN precio_correcto = 1 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(10,1)) AS pct_precio_correcto,
		CAST(100.0 * SUM(CASE WHEN material_publicitario = 1 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(10,1)) AS pct_material_publicitario,
		CAST(100.0 * 
		SUM(CASE 
				WHEN producto_exhibido = 1
				AND precio_correcto = 1
				AND material_publicitario = 1
				THEN 1
				ELSE 0
				END) / COUNT(*) AS DECIMAL(10,1)
		) AS pct_3_juntos
	FROM auditoria_pdv
	GROUP BY ciudad
)

SELECT 
	c.ciudad,
	c.puntaje_promedio,
	c.pct_exhibicion,
	c.pct_precio_correcto,
	c.pct_material_publicitario,
	c.pct_3_juntos,
	CAST(SUM((p.precio * (1 - v.descuento / 100) -  p.costo) * v.cantidad_vendida) AS DECIMAL(18,2)) utilidad_neta,
	RANK() OVER (ORDER BY SUM((p.precio * (1 - v.descuento / 100) -  costo) * v.cantidad_vendida) DESC) AS puesto_ventas,
	RANK() OVER (ORDER BY c.pct_3_juntos DESC) AS puesto_cumplimiento
FROM CumplimientoPorCiudad AS c
JOIN vendedores AS vd ON vd.ciudad = c.ciudad
JOIN ventas AS v ON v.id_vendedor = vd.id_vendedor
JOIN productos AS p ON p.id_producto = v.id_producto
GROUP BY c.ciudad, c.puntaje_promedio, c.pct_exhibicion, c.pct_precio_correcto, c.pct_material_publicitario, c.pct_3_juntos
ORDER BY utilidad_neta DESC;

-- RESPUESTA: Bogotá es la ciudad con mayor cumplimiento (42,7%) pero es la tercera con más utilidad con ($16.551.615) y Medellín es la ciudad que más utilidad tiene ($17.205.850) y la segunda con mayor cumplimiento (38,2%)

-- CONCLUSIÓN: Sí hay relación, pero no es exacta. Yopal es la última en ambos rankings, con el menor cumplimiento (16,6%) y la menor utilidad ($8.193.565), y Bucaramanga y
-- Barranquilla solo intercambian los puestos 4 y 5. En las tres primeras el orden no coincide: Bogotá tiene el mayor cumplimiento (42,7%) pero es tercera en utilidad, y
-- las tres están muy cerca entre sí ($16,6 a $17,2 millones). Ninguna ciudad se mueve más de dos puestos entre un ranking y otro. Con estos datos solo se puede decir que
-- cumplimiento y utilidad tienden a moverse juntos, no que uno cause al otro.

-- Recomendación: empezar el refuerzo en Yopal, donde ambos indicadores son más bajos,
-- y revisar por qué Bogotá cumple más pero no vende más.