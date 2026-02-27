{{ config(materialized='view') }}

WITH aircraft_state AS (

    SELECT *
    FROM {{ ref('int_adsb__aircraft_state') }}

),

registration AS (

    SELECT *
    FROM {{ ref('int_faa__aircraft_registration_latest') }}

)

SELECT
    s.aircraft_hex,
    s.observation_ts,
    s.latitude,
    s.longitude,
    s.altitude_ft,
    s.ground_speed_kt,
    s.vertical_rate_fpm,
    s.max_rssi,
    s.avg_rssi,
    s.first_load_date,
    s.last_load_date,
    s.contributing_messages,
    s._dbt_loaded_at,
    r.aircraft_n_number,
    r.serial_number,
    r.manufacturer,
    r.model_name,
    r.manufacture_year,
    r.registration_type,
    r.status_code,
    r.registrant_name,
    r.registrant_city,
    r.registrant_state,
    r.registrant_country,
    r.registration_issue_date,
    r.registration_expiration_date,
    r.ingestion_timestamp AS faa_ingestion_timestamp
FROM aircraft_state AS s
LEFT JOIN registration AS r
  ON s.aircraft_hex = r.aircraft_hex
