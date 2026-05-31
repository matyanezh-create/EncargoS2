SELECT COUNT(*) AS TOTAL_CLIENTES
FROM CLIENTE;

SELECT COUNT(*) AS TOTAL_TRAMOS
FROM TRAMO_EDAD;

SELECT COUNT(*) AS TOTAL_TIPOS
FROM TIPO_CLIENTE;

SELECT *
FROM TIPO_CLIENTE;


SET SERVEROUTPUT ON;

DECLARE

    /* Variables usando %TYPE */
    v_id_cliente      CLIENTE.ID_CLI%TYPE;
    v_renta           CLIENTE.RENTA%TYPE;
    v_nombre_comuna   COMUNA.NOMBRE_COMUNA%TYPE;

    /* Variables de cálculo */
    v_edad NUMBER;
    v_puntaje NUMBER := 0;
    v_porcentaje NUMBER;

    /* Variables de control */
    v_total_clientes NUMBER;
    v_procesados NUMBER := 0;

    /* Variables para resultado final */
    v_nombre_cliente VARCHAR2(100);
    v_correo VARCHAR2(100);

BEGIN

    /* Obtiene total clientes */
    SELECT COUNT(*)
    INTO v_total_clientes
    FROM CLIENTE;

    DBMS_OUTPUT.PUT_LINE(
        'Total clientes encontrados: '
        || v_total_clientes
    );

    /* Recorre todos los clientes */
    FOR cliente IN
    (
   SELECT c.id_cli,
       c.numrun_cli,
       c.dvrun_cli,
       c.pnombre_cli,
       c.appaterno_cli,
       c.fecha_nac_cli,
       c.renta,
       co.nombre_comuna,
       tc.nombre_tipo_cli
FROM cliente c
     LEFT JOIN comuna co
        ON c.id_comuna = co.id_comuna
     JOIN tipo_cliente tc
        ON c.id_tipo_cli = tc.id_tipo_cli
ORDER BY c.id_cli
    )
LOOP

    v_procesados := v_procesados + 1;

    v_edad :=
        TRUNC(
            MONTHS_BETWEEN(
                SYSDATE,
                cliente.fecha_nac_cli
            ) / 12
        );

    /* Reiniciar variables para cada cliente */
    v_puntaje := 0;
    v_porcentaje := 0;
    v_correo :=
      LOWER(cliente.appaterno_cli)
   || v_edad
   || '*'
   || SUBSTR(cliente.pnombre_cli,1,1)
   || TO_CHAR(cliente.fecha_nac_cli,'DD')
   || :p_mes
   || '@logicarg.cl';

v_nombre_cliente :=
      cliente.pnombre_cli
   || ' '
   || cliente.appaterno_cli;

    /* Regla B */
    IF cliente.renta > 800000
       AND UPPER(cliente.nombre_comuna) NOT IN
           ('LA REINA','LAS CONDES','VITACURA')
    THEN

        v_puntaje := ROUND(cliente.renta * 0.03);

    ELSE

        /* Regla C */
        IF UPPER(cliente.nombre_tipo_cli)
           IN ('VIP','EXTRANJERO')
        THEN

            v_puntaje := v_edad * 30;

        END IF;

    END IF;

/* Regla D */
IF v_puntaje = 0 THEN

    SELECT porcentaje
    INTO v_porcentaje
    FROM tramo_edad
    WHERE anno_vig = EXTRACT(YEAR FROM SYSDATE)
      AND v_edad BETWEEN tramo_inf
                     AND tramo_sup;

    v_puntaje :=
        ROUND(
            cliente.renta * (v_porcentaje / 100)
        );

END IF;

/* INSERT */
INSERT INTO detalle_de_clientes
(
    idc,
    rut,
    cliente,
    edad,
    puntaje,
    correo_corp,
    periodo
)
VALUES
(
    cliente.id_cli,
    cliente.numrun_cli,
    v_nombre_cliente,
    v_edad,
    v_puntaje,
    v_correo,
    :p_periodo
);

/* Mensaje de prueba */
DBMS_OUTPUT.PUT_LINE(
    'Cliente '
    || v_procesados
    || ' Puntaje: '
    || v_puntaje
);

END LOOP;

COMMIT;

END;
/



SELECT *
FROM DETALLE_DE_CLIENTES
ORDER BY IDC;