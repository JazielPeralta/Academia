/* =====================================================================
   ACADEMIA - Base de datos
   ===================================================================== */
IF DB_ID(N'AcademinaDB') IS NULL
	CREATE DATABASE AcademiaDB;
GO
USE AcademiaDB;
GO
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;
GO

/* ---------------------------------------------------------------------
   0. FUNCION AUXILIAR
   Devuelve el dia de la semana ISO (1 = Lunes ... 7 = Domingo) sin
   depender del idioma ni de DATEFIRST del servidor.
   --------------------------------------------------------------------- */

CREATE OR ALTER FUNCTION dbo.fn_DiaISO(@fecha DATE)
RETURNS TINYINT
AS
BEGIN
	RETURN CAST(((DATEPART(WEEKDAY, @fecha) + @@DATEFIRST - 2) % 7) + 1 AS TINYINT);
END;
GO

/* ---------------------------------------------------------------------
   1. CATALOGOS
   --------------------------------------------------------------------- */

CREATE TABLE nivel (
	id_nivel INT IDENTITY(1,1) NOT NULL,
	nombre NVARCHAR(50) NOT NULL,

	CONSTRAINT PK_nivel PRIMARY KEY(id_nivel),
	CONSTRAINT UQ_nivel_nombre UNIQUE(nombre)
);

CREATE TABLE cargo (
	id_cargo INT IDENTITY(1,1) NOT NULL,
	nombre NVARCHAR(50) NOT NULL,

	CONSTRAINT PK_cargo PRIMARY KEY(id_cargo),
	CONSTRAINT UQ_cargo_nombre UNIQUE(nombre)
);

CREATE TABLE tipoComprobante (
	id_tipo_comprobante INT IDENTITY(1,1) NOT NULL,
	nombre NVARCHAR(50) NOT NULL,

	CONSTRAINT PK_tipo_comprobante PRIMARY KEY(id_tipo_comprobante),
	CONSTRAINT UQ_tipo_comprobante_nombre UNIQUE(nombre)
);

CREATE TABLE metodoPago (
	id_metodo_pago INT IDENTITY(1,1) NOT NULL,
	nombre NVARCHAR(50) NOT NULL,
	CONSTRAINT PK_metodo_pago PRIMARY KEY(id_metodo_pago),
	CONSTRAINT UQ_metodo_nombre UNIQUE(nombre)
);

/* ---------------------------------------------------------------------
   2. ESTRUCTURA DE LA ACADEMIA
   Dia: 1 = Lunes, 2 = Martes, 3 = Miercoles, 4 = Jueves,
        5 = Viernes, 6 = Sabado, 7 = Domingo
   --------------------------------------------------------------------- */

CREATE TABLE sede (
	id_sede INT IDENTITY(1,1) NOT NULL,
	nombre NVARCHAR(50) NOT NULL,
	direccion NVARCHAR(150) NOT NULL,

	CONSTRAINT PK_sede PRIMARY KEY(id_sede),
	CONSTRAINT UQ_sede_nombre UNIQUE(nombre)
);

CREATE TABLE franjaHoraria (
	id_franja INT IDENTITY(1,1) NOT NULL,
	hora_inicio TIME(0) NOT NULL,
	hora_fin TIME(0) NOT NULL,

	CONSTRAINT PK_franja_horaria PRIMARY KEY(id_franja),
	CONSTRAINT UQ_franja_horas UNIQUE(hora_inicio, hora_fin),
	CONSTRAINT CK_franja_horas CHECK(hora_fin > hora_inicio)
);

CREATE TABLE grupo (
	id_grupo INT IDENTITY(1,1) NOT NULL,
	id_sede INT NOT NULL,
	id_franja INT NOT NULL,
	id_nivel INT NOT NULL,
	capacidad INT NOT NULL,

	CONSTRAINT PK_grupo PRIMARY KEY(id_grupo),
	CONSTRAINT FK_grupo_sede FOREIGN KEY(id_sede) REFERENCES sede(id_sede),
	CONSTRAINT FK_grupo_franja FOREIGN KEY(id_franja) REFERENCES franjaHoraria(id_franja),
	CONSTRAINT FK_grupo_nivel FOREIGN KEY(id_nivel) REFERENCES nivel(id_nivel),
	CONSTRAINT CK_grupo_capacidad CHECK(capacidad > 0)
);

CREATE TABLE grupoDia(
	id_grupo INT NOT NULL,
	dia TINYINT NOT NULL,
	
	CONSTRAINT PK_grupoDia PRIMARY KEY(id_grupo, dia),
	CONSTRAINT FK_grupoDia_grupo FOREIGN KEY(id_grupo) REFERENCES grupo(id_grupo),
	CONSTRAINT CK_grupoDia_dia CHECK(dia BETWEEN 1 AND 7)
);
go

CREATE TABLE DiaSemana (
    id_dia  TINYINT NOT NULL CONSTRAINT PK_DiaSemana PRIMARY KEY,
    Nombre NVARCHAR(10) NOT NULL CONSTRAINT UQ_DiaSemana_Nombre UNIQUE
);

/* ---------------------------------------------------------------------
   3. PERSONAS
   --------------------------------------------------------------------- */
CREATE TABLE apoderado(
	id_apoderado INT IDENTITY(1,1) NOT NULL,
	nombres NVARCHAR(80) NOT NULL,
	apellidos NVARCHAR(80) NOT NULL,
	dni VARCHAR(15) NOT NULL,
	telefono VARCHAR(20) NOT NULL,
	correo NVARCHAR(120) NULL,
	parentesco NVARCHAR(30) NULL,
	
	CONSTRAINT PK_apoderado PRIMARY KEY(id_apoderado),
	CONSTRAINT UQ_apoderado_dni UNIQUE(dni)
);

CREATE TABLE alumno(
	id_alumno INT IDENTITY(1,1) NOT NULL,
	nombres NVARCHAR(80) NOT NULL,
	apellidos NVARCHAR(80) NOT NULL,
	dni VARCHAR(15) NOT NULL,
	direccion NVARCHAR(150) NOT NULL,
	sexo CHAR(1) NULL,
	fecha_nac DATE NOT NULL,
	telefono VARCHAR(20) NULL,
	correo NVARCHAR(120) NULL,
	id_apoderado INT NULL,

	CONSTRAINT PK_alumno PRIMARY KEY(id_alumno),
	CONSTRAINT UQ_alumno_dni UNIQUE(dni),
	CONSTRAINT FK_alumno_apoderado FOREIGN KEY(id_apoderado) REFERENCES apoderado(id_apoderado),
	CONSTRAINT CK_alumno_sexo CHECK(sexo IN ('M','F')),
	CONSTRAINT CK_alumno_fechaNac CHECK(fecha_nac <= CAST(GETDATE() AS DATE)),
	CONSTRAINT CK_alumno_apoderado CHECK(
		id_apoderado IS NOT NULL
		OR DATEADD(YEAR, 18, fecha_nac) <= CAST(GETDATE() AS DATE)
	)
);

CREATE TABLE trabajador(
	id_trabajador INT IDENTITY(1,1) NOT NULL,
	nombres NVARCHAR(80) NOT NULL,
	apellidos NVARCHAR(80) NOT NULL,
	telefono VARCHAR(20) NULL,
	id_cargo INT NOT NULL,
	estado NVARCHAR(10) NOT NULL CONSTRAINT DF_trabajador_estado DEFAULT N'Activo',

	CONSTRAINT PK_trabajador PRIMARY KEY(id_trabajador),
	CONSTRAINT FK_trabajador_cargo FOREIGN KEY(id_cargo) REFERENCES cargo(id_cargo),
	CONSTRAINT CK_trabajador_estado CHECK(estado IN (N'Activo', N'Inactivo'))
);

CREATE TABLE trabajadorSede(
	id_trabajador INT NOT NULL,
	id_sede INT NOT NULL,
	CONSTRAINT PK_trabajadorSede PRIMARY KEY(id_trabajador, id_sede),
	CONSTRAINT FK_trabSede_trabajador FOREIGN KEY(id_trabajador) REFERENCES trabajador(id_trabajador),
	CONSTRAINT FK_trabSede_sede FOREIGN KEY(id_sede) REFERENCES sede(id_sede)
);

CREATE TABLE trabajadorTurno(
	id_trabajador INT NOT NULL,
	id_sede INT NOT NULL,
	id_franja INT NOT NULL,
	dia TINYINT NOT NULL,

	CONSTRAINT PK_trabajadorTurno PRIMARY KEY(id_trabajador, id_sede, id_franja, dia),
	CONSTRAINT FK_turno_trabajadorSede FOREIGN KEY(id_trabajador, id_sede) REFERENCES trabajadorSede(id_trabajador, id_sede),
	CONSTRAINT FK_turno_franja FOREIGN KEY(id_franja) REFERENCES franjaHoraria(id_franja),
	CONSTRAINT CK_turno_dia CHECK(dia BETWEEN 1 AND 7)
);
GO

/* ---------------------------------------------------------------------
   4. VENTA Y PAGOS
   --------------------------------------------------------------------- */
CREATE TABLE paquete (
    id_paquete      INT IDENTITY(1,1) NOT NULL,
    nombre         NVARCHAR(80)  NOT NULL,
    cantidadClases INT           NOT NULL,
    precio         DECIMAL(10,2) NOT NULL,
    CONSTRAINT PK_Paquete        PRIMARY KEY (id_paquete),
    CONSTRAINT UQ_Paquete_Nombre UNIQUE (Nombre),
    CONSTRAINT CK_Paquete_Cant   CHECK (CantidadClases > 0),
    CONSTRAINT CK_Paquete_Precio CHECK (Precio >= 0)
);

CREATE TABLE matricula(
	id_matricula    INT IDENTITY(1,1) NOT NULL,
    id_alumno       INT NOT NULL,
    id_grupo        INT NOT NULL,
    id_paquete      INT NOT NULL,
	fecha_matricula DATE NOT NULL CONSTRAINT DF_matricula_fecha DEFAULT CAST(GETDATE() AS DATE),
	estado NVARCHAR(12) NOT NULL CONSTRAINT DF_matricula_estado DEFAULT N'Pendiente',

	CONSTRAINT PK_matricula PRIMARY KEY(id_matricula),
	CONSTRAINT UQ_matricula_grupo UNIQUE(id_matricula, id_grupo),
	CONSTRAINT FK_matricula_alumno FOREIGN KEY(id_alumno) REFERENCES alumno(id_alumno),
	CONSTRAINT FK_matricula_grupo FOREIGN KEY(id_grupo) REFERENCES grupo(id_grupo),
	CONSTRAINT FK_matricula_paquete FOREIGN KEY(id_paquete) REFERENCES paquete(id_paquete),
	CONSTRAINT CK_matricula_estado CHECK(estado IN (N'Pendiente', N'Activa', N'Finalizada'))
);

-- EVITA DOS MATRICULAS PENDIENTES DUPLICADAS DEL MISMO ALUMNO EN EL MISMO GRUPO
CREATE UNIQUE INDEX UX_matricula_pendiente
	ON matricula(id_alumno, id_grupo) WHERE estado = N'Pendiente';

CREATE TABLE comprobantePago(
	id_comprobante INT IDENTITY(1,1) NOT NULL,
	id_matricula INT NOT NULL,
	id_tipo_comprobante INT NOT NULL,
	id_metodo_pago INT NOT NULL,
	fecha_emision DATE NOT NULL CONSTRAINT DF_comprobante_fecha DEFAULT CAST(GETDATE() AS DATE),
	monto_total DECIMAL(10,2) NOT NULL,
	
	CONSTRAINT PK_comprobantePago PRIMARY KEY(id_comprobante),
	CONSTRAINT FK_comprobante_matricula FOREIGN KEY(id_matricula) REFERENCES matricula(id_matricula),
	CONSTRAINT FK_comprobante_tipo FOREIGN KEY(id_tipo_comprobante) REFERENCES tipoComprobante(id_tipo_comprobante),
	CONSTRAINT FK_comprobante_metodo FOREIGN KEY(id_metodo_pago) REFERENCES metodoPago(id_metodo_pago),
	CONSTRAINT CK_comprobante_monto CHECK(monto_total > 0)
);
GO

/* ---------------------------------------------------------------------
   5. CLASES Y ASISTENCIA
   --------------------------------------------------------------------- */
-- UNA CLASE REAL DE UN GRUPO EN UNA FECHA CONCRETA
CREATE TABLE sesion(
	id_sesion INT IDENTITY(1,1) NOT NULL,
	id_grupo INT NOT NULL,
	fecha DATE NOT NULL,
	id_trabajador INT NULL,

	CONSTRAINT PK_sesion PRIMARY KEY(id_sesion),
	CONSTRAINT UQ_sesion_grupoFecha UNIQUE(id_grupo, fecha),
	CONSTRAINT UQ_sesion_idGrupo UNIQUE(id_sesion, id_grupo),
	CONSTRAINT FK_sesion_grupo FOREIGN KEY(id_grupo) REFERENCES grupo(id_grupo),
	CONSTRAINT FK_sesion_trabajador FOREIGN KEY(id_trabajador) REFERENCES trabajador(id_trabajador)
);

CREATE TABLE clasePrueba(
	id_clase_prueba INT IDENTITY(1,1) NOT NULL,
	id_alumno INT NOT NULL,
	id_sesion INT NOT NULL,
	fecha_solicitud DATE NOT NULL CONSTRAINT DF_prueba_fecha DEFAULT CAST(GETDATE() AS DATE),
	estado NVARCHAR(12) NOT NULL CONSTRAINT DF_prueba_estado DEFAULT N'Solicitada',
	observacion NVARCHAR(300) NULL,

	CONSTRAINT PK_clasePrueba PRIMARY KEY(id_clase_prueba),
	CONSTRAINT FK_prueba_alumno FOREIGN KEY(id_alumno) REFERENCES alumno(id_alumno),
	CONSTRAINT FK_prueba_sesion FOREIGN KEY(id_sesion) REFERENCES sesion(id_sesion),
	CONSTRAINT CK_prueba_estado CHECK (
		(estado = N'Solicitada' AND id_sesion IS NULL)
		OR (estado IN (N'Programada', N'Finalizada') AND id_sesion IS NOT NULL)
		OR estado = N'Cancelada'
	)
);

-- Solo una prueba vigente por alumno
CREATE UNIQUE INDEX UX_prueba_vigente
	ON clasePrueba(id_alumno) WHERE estado IN (N'Solicitada', N'Programada');

-- Y solo una prueba finalizada por alumno
CREATE UNIQUE INDEX UX_prueba_finalizada
	ON clasePrueba(id_alumno) WHERE estado = N'Finalizada';

/* Lista de asistencia: solo se registra a quien ASISTE (no hay faltas).
   Cada fila es de una matricula (alumno regular) O de una clase de prueba. */
CREATE TABLE asistencia(
	id_asistencia INT IDENTITY(1,1) NOT NULL,
	id_sesion INT NOT NULL,
	id_grupo INT NOT NULL,
	id_matricula INT NULL,
	id_clase_prueba INT NULL,

	CONSTRAINT PK_asistencia PRIMARY KEY(id_asistencia),
	--la sesion debe de ser del grupo indicado
	CONSTRAINT FK_asistencia_sesion_grupo FOREIGN KEY(id_sesion, id_grupo) REFERENCES sesion(id_sesion, id_grupo),
	--la matricula debe ser del mismo grupo que la sesion
	CONSTRAINT FK_asistencia_matricula_grupo FOREIGN KEY(id_matricula, id_grupo) REFERENCES matricula(id_matricula, id_grupo),
	CONSTRAINT FK_asistencia_prueba FOREIGN KEY(id_clase_prueba) REFERENCES clasePrueba(id_clase_prueba),
	--O es una matricula, O es de una prueba (nunca ambas ni ninguna)
	CONSTRAINT CK_asistencia_origen CHECK(
		(id_matricula IS NOT NULL AND id_clase_prueba IS NULL)
		OR (id_matricula IS NULL AND id_clase_prueba IS NOT NULL)
	)
);

-- Un alumno no puede quedar registrado dos veces en la misma sesion
CREATE UNIQUE INDEX UX_asistencia_matricula
	ON asistencia(id_sesion, id_matricula) WHERE id_matricula IS NOT NULL;
CREATE UNIQUE INDEX UX_asistencia_prueba
	ON asistencia(id_sesion, id_clase_prueba) WHERE id_clase_prueba IS NOT NULL;
GO

/* ---------------------------------------------------------------------
   6. INDICES DE APOYO (consultas frecuentes)
   --------------------------------------------------------------------- */
CREATE INDEX IX_matricula_alumno ON matricula(id_alumno);
CREATE INDEX IX_matricula_grupo ON matricula(id_grupo, estado);
CREATE INDEX IX_sesion_fecha ON sesion(fecha);
CREATE INDEX IX_asistencia_matricula ON asistencia(id_matricula);
CREATE INDEX IX_comprobante_matricula ON comprobantePago(id_matricula);
GO

/* ---------------------------------------------------------------------
   7. VISTAS
   --------------------------------------------------------------------- */
-- Clases contratadas, usadas y restantes por matricula (no se guardan, se calculan)
CREATE OR ALTER VIEW VW_clasesRestantes AS
SELECT	m.id_matricula,
		m.id_alumno,
		m.id_grupo,
		m.estado,
		p.cantidadClases AS Contratadas,
		COUNT(a.id_asistencia) AS Usadas,
		p.cantidadClases - COUNT(a.id_asistencia) AS Restantes
FROM matricula m
JOIN paquete p ON p.id_paquete = m.id_paquete
LEFT JOIN asistencia a ON a.id_matricula = m.id_matricula
GROUP BY m.id_matricula, m.id_alumno, m.id_grupo, m.estado, p.cantidadClases;
GO

-- Asistencia con fecha, sede, horario, alumno y tipo (Regular / Prueba)
CREATE OR ALTER VIEW VW_asistencia AS
SELECT	a.id_asistencia,
		a.id_sesion,
		s.fecha,
		sd.nombre AS Sede,
		f.hora_inicio,
		f.hora_fin,
		al.id_alumno,
		al.nombres,
		al.apellidos,
		CASE WHEN a.id_clase_prueba IS NOT NULL THEN N'Prueba' ELSE N'Regular' END AS Tipo
FROM asistencia a
JOIN sesion s ON s.id_sesion = a.id_sesion
JOIN grupo g ON g.id_grupo = s.id_grupo
JOIN sede sd             ON sd.id_sede = g.id_sede
JOIN franjaHoraria f     ON f.id_franja = g.id_franja
LEFT JOIN matricula m    ON m.id_matricula = a.id_matricula
LEFT JOIN clasePrueba cp ON cp.id_clase_prueba = a.id_clase_prueba
JOIN alumno al           ON al.id_alumno = COALESCE(m.id_alumno, cp.id_alumno);
GO

-- Alerta de renovacion: matriculas activas a las que les queda 1 clase.
-- Va al apoderado si el alumno tiene uno; si no, al propio alumno. Es solo informativa.
CREATE OR ALTER VIEW VW_alertaRenovacion AS
SELECT	m.id_matricula,
		CONCAT(al.nombres, N' ', al.apellidos) AS Alumno,
		CASE WHEN ap.id_apoderado IS NOT NULL
			THEN CONCAT(ap.nombres, N' ', ap.apellidos)
			ELSE CONCAT(al.nombres, N' ', al.apellidos) END AS Destinatario,
		COALESCE(ap.telefono, al.telefono) AS TelefonoAviso,
		COALESCE(ap.correo, al.correo) AS CorreoAviso,
		v.Restantes
FROM VW_clasesRestantes v
JOIN matricula m        ON m.id_matricula = v.id_matricula
JOIN alumno al          ON al.id_alumno = m.id_alumno
LEFT JOIN Apoderado ap  ON ap.id_apoderado = al.id_apoderado
WHERE m.estado = N'Activa'
	AND v.Restantes = 1;
GO

/* ---------------------------------------------------------------------
   8. TRIGGERS (reglas que un CHECK no puede validar entre tablas)
   --------------------------------------------------------------------- */

CREATE OR ALTER TRIGGER TRG_matricula_capacidad ON matricula
AFTER INSERT, UPDATE
AS
BEGIN
	SET NOCOUNT ON;
	IF EXISTS (
		SELECT 1
		FROM grupo g
		WHERE g.id_grupo IN (SELECT id_grupo FROM inserted)
			AND (SELECT COUNT(DISTINCT m.id_alumno)
				FROM matricula m
				WHERE m.id_grupo = g.id_grupo
					AND m.estado IN (N'Pendiente', N'Activa')) > g.capacidad
	)
	BEGIN
		ROLLBACK TRANSACTION;
		THROW 50001, N'El grupo alcanzó su capacidad maxima.', 1;
	END
END;
GO

--8.2 Al registrar el pago la matricula pendiente pasa a activa
CREATE OR ALTER TRIGGER TRG_comprobante_activar ON comprobantePago
AFTER INSERT
AS
BEGIN
	SET NOCOUNT ON;
	UPDATE m
		SET estado = N'Activa'
	FROM matricula m
	JOIN inserted i ON i.id_matricula = m.id_matricula
	WHERE m.estado = N'Pendiente';
END;
GO

-- 8.3 Sesion: la fecha debe ser un dia del grupo y el profesor debe tener turno
CREATE OR ALTER TRIGGER TRG_sesion_validar ON sesion
AFTER INSERT, UPDATE
AS
BEGIN
	SET NOCOUNT ON;

	IF EXISTS (
		SELECT 1
		FROM inserted i
		WHERE NOT EXISTS (SELECT 1 FROM grupoDia gd
							WHERE gd.id_grupo = i.id_grupo
							AND gd.dia = dbo.fn_DiaISO(i.fecha))
	)
	BEGIN 
		ROLLBACK TRANSACTION;
		THROW 50010, N'La fecha de la sesion no corresponde a un dia del grupo', 1;
	END

	IF EXISTS (
		SELECT 1
		FROM inserted i
		JOIN grupo g ON g.id_grupo = i.id_grupo
		WHERE i.id_trabajador IS NOT NULL
			AND NOT EXISTS (SELECT 1 FROM trabajadorTurno t
							WHERE t.id_trabajador = i.id_trabajador
							AND t.id_sede = g.id_sede
							AND t.id_franja = g.id_franja
							AND t.dia = dbo.fn_DiaISO(i.fecha))
	)
	BEGIN
		ROLLBACK TRANSACTION;
		THROW 50011, N'El profesor no tiene turno en esa sede, horario y dia', 1;
	END
END;
GO

-- 8.4 Asistencia: valida reglas y actualiza estados
CREATE OR ALTER TRIGGER TRG_asistencia_validar ON asistencia
AFTER INSERT
AS
BEGIN
	SET NOCOUNT ON;

	-- (a) Solo se registra asistencia a matriculas Activas
	IF EXISTS (SELECT 1 FROM inserted i
				JOIN matricula m ON m.id_matricula = i.id_matricula
				WHERE m.estado <> N'Activa')
	BEGIN
		ROLLBACK TRANSACTION;
		THROW 50020, N'Solo se puede registrar asistencia a matriculas Activas.', 1;
	END

	-- (b) Si el alumno tiene varias matriculas Activas en el grupo, se descuenta de la mas antigua
	IF EXISTS (SELECT 1
				FROM inserted i
				JOIN matricula m ON m.id_matricula = i.id_matricula
				JOIN matricula o ON o.id_alumno = m.id_alumno
								AND o.id_grupo = m.id_grupo
								AND o.estado = N'Activa'
								AND (o.fecha_matricula < m.fecha_matricula
								OR (o.fecha_matricula = m.fecha_matricula AND o.id_matricula < m.id_matricula)))
	BEGIN 
		ROLLBACK TRANSACTION;
		THROW 50021, N'La asistencia debe descontarse de la matricula Activa mas antigua.', 1;
	END

	-- (c) No se pueden usar mas clases de las contratadas
	IF EXISTS (SELECT 1
				FROM VW_clasesRestantes v
				WHERE v.id_matricula IN (SELECT id_matricula FROM inserted where id_matricula IS NOT NULL)
				AND v.Restantes < 0)
	BEGIN
		ROLLBACK TRANSACTION;
		THROW 50022, N'La matricula no tiene clases disponibles.', 1;
	END

	-- (d) La clase de prueba debe estar Programada y ser de esta misma sesion
	IF EXISTS (SELECT 1
				FROM inserted i 
				JOIN clasePrueba cp ON cp.id_clase_prueba = i.id_clase_prueba
				WHERE cp.estado <> N'Programada'
				OR cp.id_sesion <> i.id_sesion)
	BEGIN
		ROLLBACK TRANSACTION;
		THROW 50023, N'La clase de prueba debe estar Programada y corresponder a esta sesion.', 1;
	END;

	-- Actualizacion de estados
	UPDATE m
		SET estado = N'Finalizada'
	FROM matricula m
	JOIN VW_clasesRestantes v ON v.id_matricula = m.id_matricula
	WHERE m.id_matricula IN (SELECT id_matricula FROM inserted WHERE id_matricula IS NOT NULL)
	AND m.estado = N'Activa'
	AND v.Restantes = 0;

	UPDATE cp
		SET estado = N'Finalizada'
		FROM clasePrueba cp
		JOIN inserted i ON i.id_clase_prueba = cp.id_clase_prueba;
END;
GO

PRINT N'Esquema de AcademiaDB creado correctamente.';
GO
