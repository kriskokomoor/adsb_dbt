{{ config(materialized='table') }}

WITH staged AS (

    SELECT *
    FROM {{ ref('stg_faa__aircraft_registration') }}
    WHERE aircraft_hex IS NOT NULL

),

ranked AS (

    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY aircraft_hex
            ORDER BY
                registration_expiration_date DESC NULLS LAST,
                registration_issue_date DESC NULLS LAST,
                ingestion_timestamp DESC
        ) AS row_priority
    FROM staged

)

SELECT
    aircraft_hex,
    aircraft_n_number,
    serial_number,
    manufacturer,
    model_name,
    manufacture_year,
    registration_type,
    status_code,
    registrant_name,
    registrant_city,
    registrant_state,
    registrant_country,
    registration_issue_date,
    registration_expiration_date,
    ingestion_timestamp
FROM ranked
WHERE row_priority = 1
