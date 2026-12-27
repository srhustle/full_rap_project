CLASS lhc_zr_01aconn211023 DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS:
      get_global_authorizations FOR GLOBAL AUTHORIZATION
        IMPORTING
        REQUEST requested_authorizations FOR Connection
        RESULT result,
      CheckSemanticKey FOR VALIDATE ON SAVE
       keys FOR Connection~CheckSemanticKey,
      GetCities FOR DETERMINE ON SAVE
       keys FOR Connection~GetCities.
ENDCLASS.

CLASS lhc_zr_01aconn211023 IMPLEMENTATION.
  METHOD get_global_authorizations.
  ENDMETHOD.
  METHOD CheckSemanticKey.

    READ ENTITIES OF zr_01aconn211023 IN LOCAL MODE
    ENTITY Connection
    FIELDS ( Connid Carrid )
    WITH CORRESPONDING #( keys )
    RESULT DATA(connections).
    DATA reported_record LIKE LINE OF reported-connection.
    DATA failed_record LIKE LINE OF failed-connection.
    LOOP AT connections INTO DATA(connection).


      SELECT FROM z01aconn211023
      FIELDS uuid
      WHERE carrid = @connection-Carrid AND
            connid = @connection-Connid AND
            uuid <> @connection-uuid

      UNION
      SELECT FROM z01aconn211023_d
      FIELDS uuid
      WHERE carrid = @connection-Carrid AND
            connid = @connection-Connid AND
            uuid <> @connection-uuid

      INTO TABLE @DATA(check_result).

      IF check_result IS NOT INITIAL.
        DATA(message) = me->new_message(
            id = 'ZMCS4D400_2110232'
            number = '001'
            severity = ms-error
            v1 = connection-Carrid
            v2 = connection-Connid
        ).

        failed_record-%tky = connection-%tky.
        APPEND failed_record TO failed-connection.

        reported_record-%tky = connection-%tky.
        reported_record-%msg = message.
        reported_record-%element-carrid = if_abap_behv=>mk-on.
        reported_record-%element-connid = if_abap_behv=>mk-on.


        APPEND reported_record TO reported-connection.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD GetCities.
    DATA upd_conn TYPE TABLE FOR UPDATE zr_01aconn211023.
    READ ENTITIES OF zr_01aconn211023 IN LOCAL MODE
    ENTITY Connection
    FIELDS ( AirportFrom AirportTo )
    WITH CORRESPONDING #( keys )
    RESULT DATA(connections).

    LOOP AT connections INTO DATA(connection).
      SELECT SINGLE FROM /DMO/I_Airport
      FIELDS City, CountryCode
      WHERE AirportID = @connection-AirportFrom
      INTO ( @connection-CityFrom, @connection-CountryCode ).


      SELECT SINGLE FROM /DMO/I_Airport
      FIELDS City, CountryCode
      WHERE AirportID = @connection-AirportTo
      INTO ( @connection-CityTo, @connection-CountryCode ).

      MODIFY connections FROM connection.
    ENDLOOP.

    upd_conn = CORRESPONDING #( connections ).

    MODIFY ENTITIES OF zr_01aconn211023 IN LOCAL MODE
    ENTITY Connection
    UPDATE FIELDS ( CityFrom CityTo CountryTo CountryFrom )
    WITH upd_conn
    REPORTED DATA(reported_conn).

    reported-connection = CORRESPONDING #( reported_conn-connection ).
  ENDMETHOD.

ENDCLASS.
