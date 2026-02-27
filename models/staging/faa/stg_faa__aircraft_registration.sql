{{ config(materialized='view') }}

WITH source AS (

    SELECT *
    FROM {{ source('faa_raw', 'raw_faa_registry') }}

),

renamed AS (

    SELECT
        NULLIF(UPPER(TRIM(COALESCE(icao_hex, "MODE S CODE HEX"))), '') AS aircraft_hex,
        NULLIF(UPPER(TRIM(CAST("N-NUMBER" AS TEXT))), '')               AS aircraft_n_number,
        NULLIF(TRIM(CAST("SERIAL NUMBER" AS TEXT)), '')                 AS serial_number,
        NULLIF(TRIM("MFR MDL CODE"), '')                                AS manufacturer,
        NULLIF(TRIM(" KIT MODEL"), '')                                  AS model_name,
        NULLIF(REGEXP_REPLACE(COALESCE("YEAR MFR", ''), '[^0-9]', '', 'g'), '')::INT AS manufacture_year,
        NULLIF(TRIM("TYPE REGISTRANT"), '')                             AS registration_type,
        NULLIF(TRIM("STATUS CODE"), '')                                 AS status_code,
        NULLIF(TRIM("NAME"), '')                                        AS registrant_name,
        NULLIF(TRIM("CITY"), '')                                        AS registrant_city,
        NULLIF(TRIM("STATE"), '')                                       AS registrant_state,
        NULLIF(TRIM("COUNTRY"), '')                                     AS registrant_country,
        NULLIF(TRIM(CAST("CERT ISSUE DATE" AS TEXT)), '')::DATE         AS registration_issue_date,
        NULLIF(TRIM(CAST("EXPIRATION DATE" AS TEXT)), '')::DATE         AS registration_expiration_date,
        now()                                                           AS ingestion_timestamp
    FROM source
)

SELECT *
FROM renamed
