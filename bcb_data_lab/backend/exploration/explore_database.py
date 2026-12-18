# %% Imports
import pandas as pd
from loguru import logger

from settings import Settings
from database import get_db_connection
from logging_config import configure_logging

# %% Configurações
settings = Settings()

configure_logging(settings, "etl")

# %% Identidade da conexão
with get_db_connection(settings) as conn:
    with conn.cursor() as cur:
        cur.execute("""
            SELECT
                current_database() AS database_name,
                current_user AS database_user,
                current_schema() AS schema_name,
                inet_server_port() AS server_port
        """)

        identity = cur.fetchone()

logger.info("Conexão PostgreSQL validada.")

identity

# %% Séries cadastradas
with get_db_connection(settings) as conn:
    with conn.cursor() as cur:
        cur.execute("""
            SELECT *
            FROM public.series
            ORDER BY series_code
        """)

        df_series = pd.DataFrame(cur.fetchall())

df_series

# %% Quantidade de registros
with get_db_connection(settings) as conn:
    with conn.cursor() as cur:
        cur.execute("""
            SELECT
                (SELECT COUNT(*) FROM public.series)
                    AS series_count,
                (SELECT COUNT(*) FROM public.calendar)
                    AS calendar_count,
                (SELECT COUNT(*) FROM public.observations)
                    AS observations_count
        """)

        counts = cur.fetchone()

counts


# %% Validação do fechamento em caso de exceção
try:
    with get_db_connection(settings) as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT 1 AS status")

            raise RuntimeError("Falha simulada.")

except RuntimeError as exc:
    logger.info("Exceção capturada: {}", exc)

assert conn.closed

logger.info("Fechamento automático validado.")

# %% Validação do uso incorreto
connection = get_db_connection(settings)

try:
    connection.cursor()

except AttributeError:
    logger.info("Uso incorreto bloqueado.")

else:
    raise AssertionError("A proteção não funcionou.")

# %%
