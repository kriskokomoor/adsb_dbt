{{ config(
    materialized='incremental',
    unique_key=['aircraft_hex','observation_ts'],
    incremental_strategy='delete+insert',
    on_schema_change='append_new_columns'
) }}

WITH source AS (

    SELECT *
    FROM {{ source('raw_adsb','raw_adsb_observations') }}

    {% if is_incremental() %}
      WHERE timestamp >
        (
          SELECT COALESCE(MAX(observation_ts), '1900-01-01')
          FROM {{ this }}
        )
    {% endif %}

),

typed AS (

    SELECT
        timestamp::timestamp        AS observation_ts,
        icao_hex::text              AS aircraft_hex,
        lat::double precision       AS latitude,
        lon::double precision       AS longitude,
        altitude_ft::integer        AS altitude_ft,
        ground_speed::double precision AS ground_speed_kt,
        vertical_rate::integer      AS vertical_rate_fpm,
        rssi::double precision      AS signal_strength,
        load_date::timestamp        AS load_date,
        NOW()                       AS _dbt_loaded_at
    FROM source

)

SELECT *
FROM typed