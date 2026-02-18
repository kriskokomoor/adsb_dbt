{{ config(
    materialized='incremental',
    unique_key=['aircraft_hex','observation_ts'],
    incremental_strategy='delete+insert'
) }}

WITH staged AS (

    SELECT *
    FROM {{ ref('stg_adsb__observations') }}

    {% if is_incremental() %}
      WHERE observation_ts >
        (
          SELECT COALESCE(MAX(observation_ts), '1900-01-01')
          FROM {{ this }}
        ) - INTERVAL '5 seconds'
    {% endif %}

),

bucketed AS (

    SELECT
        aircraft_hex,

        -- 1-second reconstruction bucket
        date_trunc('second', observation_ts) AS observation_ts,

        latitude,
        longitude,
        altitude_ft,
        ground_speed_kt,
        vertical_rate_fpm,
        signal_strength,
        load_date

    FROM staged

),

condensed AS (

    SELECT
        aircraft_hex,
        observation_ts,

        MAX(latitude)           AS latitude,
        MAX(longitude)          AS longitude,
        MAX(altitude_ft)        AS altitude_ft,
        MAX(ground_speed_kt)    AS ground_speed_kt,
        MAX(vertical_rate_fpm)  AS vertical_rate_fpm,

        MAX(signal_strength)    AS max_rssi,
        AVG(signal_strength)    AS avg_rssi,

        MIN(load_date)          AS first_load_date,
        MAX(load_date)          AS last_load_date,

        COUNT(*)                AS contributing_messages,

        NOW()                   AS _dbt_loaded_at

    FROM bucketed
    GROUP BY aircraft_hex, observation_ts

)

SELECT *
FROM condensed