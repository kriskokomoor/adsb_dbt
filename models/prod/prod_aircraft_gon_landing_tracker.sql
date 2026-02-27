
{{ config(
    materialized='incremental',
    unique_key=['aircraft_hex', 'first_contact_ts'],
    incremental_strategy='delete+insert'
) }}

WITH observations AS (

    SELECT *
    FROM {{ ref('int_adsb__aircraft_state') }}

    {% if is_incremental() %}
      WHERE observation_ts >
        (
          SELECT COALESCE(MAX(last_contact_ts), '1900-01-01')
          FROM {{ this }}
        ) - INTERVAL '1 day'
    {% else %}
        WHERE observation_ts > NOW() - INTERVAL '1 day'
    {% endif %}

),

gon_observations AS (

    SELECT
        *,
        -- ST_DISTANCE(
        --     ST_MAKEPOINT(longitude, latitude),
        --     ST_MAKEPOINT(-72.0451389, 41.3300556)
        -- ) / 1609.34 AS distance_from_gon_miles -- Convert meters to miles
        earth_distance(
            ll_to_earth(latitude, longitude),
            ll_to_earth(41.3300556, -72.0451389)
        ) / 1609.34 AS distance_from_gon_miles
    FROM observations

),

landing_events AS (

    SELECT *
    FROM gon_observations
    WHERE
        altitude_ft < 200
        AND distance_from_gon_miles <= 2

),

sessionize_events AS (

    SELECT
        *,
        CASE
            WHEN
                LAG(observation_ts) OVER (PARTITION BY aircraft_hex ORDER BY observation_ts)
                IS NULL
                THEN 1
            WHEN
                EXTRACT(EPOCH FROM (observation_ts - LAG(observation_ts) OVER (PARTITION BY aircraft_hex ORDER BY observation_ts)))
                > 600 -- 10 minutes
                THEN 1
            ELSE 0
        END AS is_new_session
    FROM landing_events

),

sessions AS (

    SELECT
        aircraft_hex,
        SUM(is_new_session) OVER (PARTITION BY aircraft_hex ORDER BY observation_ts) AS session_id,
        observation_ts
    FROM sessionize_events

),

session_summary AS (
    SELECT
        aircraft_hex,
        session_id,
        MIN(observation_ts) AS first_contact_ts,
        MAX(observation_ts) AS last_contact_ts
    FROM sessions
    GROUP BY
        aircraft_hex,
        session_id
)

SELECT
    s.aircraft_hex,
    -- faa.aircraft_n_number,
    -- faa.owner,  -- Note: Owner information is not available in the provided FAA staging model
    s.first_contact_ts,
    s.last_contact_ts
FROM session_summary AS s
-- LEFT JOIN {{ ref('stg_faa__aircraft_registration') }} AS faa
--   ON s.aircraft_hex = faa.aircraft_hex -- Note: aircraft_hex is not available in stg_faa__aircraft_registration
