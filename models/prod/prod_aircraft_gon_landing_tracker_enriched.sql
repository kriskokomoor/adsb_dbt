{{ config(
    materialized='incremental',
    unique_key=['aircraft_hex', 'first_contact_ts'],
    incremental_strategy='delete+insert'
) }}

WITH observations AS (

    SELECT *
    FROM {{ ref('int_adsb__aircraft_state_enriched') }}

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
                > 600
                THEN 1
            ELSE 0
        END AS is_new_session
    FROM landing_events

),

sessions AS (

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
        SUM(is_new_session) OVER (PARTITION BY aircraft_hex ORDER BY observation_ts) AS session_id,
        observation_ts
    FROM sessionize_events

),

session_summary AS (
    SELECT
        aircraft_hex,
        session_id,
        MIN(observation_ts) AS first_contact_ts,
        MAX(observation_ts) AS last_contact_ts,
        MAX(aircraft_n_number) AS aircraft_n_number,
        MAX(serial_number) AS serial_number,
        MAX(manufacturer) AS manufacturer,
        MAX(model_name) AS model_name,
        MAX(manufacture_year) AS manufacture_year,
        MAX(registration_type) AS registration_type,
        MAX(status_code) AS status_code,
        MAX(registrant_name) AS registrant_name,
        MAX(registrant_city) AS registrant_city,
        MAX(registrant_state) AS registrant_state,
        MAX(registrant_country) AS registrant_country,
        MAX(registration_issue_date) AS registration_issue_date,
        MAX(registration_expiration_date) AS registration_expiration_date
    FROM sessions
    GROUP BY
        aircraft_hex,
        session_id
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
    first_contact_ts,
    last_contact_ts
FROM session_summary
