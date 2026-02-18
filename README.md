### ADS-B Data Pipeline

Try running the following commands:
- dbt run
- dbt test


### Features:
 - Database of observations (via readsb()) from the area around Groton New London Airport (GON)
 - Raw data also includes FAA registration data
 - Airflow dags to acquire raw data
 - dbt models to normalize, clean, join, filter, aggregate data sources
