# %% Imports
from datetime import date
from decimal import Decimal

import pandas as pd
import psycopg
from loguru import logger

from settings import BACKEND_DIR, Settings
from logging_config import configure_logging
from database import get_db_connection
from transform import read_raw, transform_silver
from load import load_silver

# %% Configurações
settings = Settings()

configure_logging(settings, "etl")

start_date = date(2025, 11, 1)
end_date = date(2025, 11, 30)

raw_root = BACKEND_DIR / settings.raw_local_path


# %% Preparação das observações
frames = []

for series_code in (432, 433, 1):
    pattern = f"{start_date:%Y%m%d}_{end_date:%Y%m%d}_*.json"

    files = sorted((raw_root / "sgs" / str(series_code)).rglob(pattern))

    if not files:
        raise FileNotFoundError(f"Nenhum RAW encontrado para SGS {series_code}.")

    payload = read_raw(files[-1])

    df = transform_silver(
        payload=payload,
        series_code=series_code,
        start_date=start_date,
        end_date=end_date,
    )

    frames.append(df)

df_observations = pd.concat(
    frames,
    ignore_index=True,
)

assert len(df_observations) == 50

df_observations


# %% Verificação inicial do banco
with get_db_connection(settings) as conn:
    with conn.cursor() as cur:
        cur.execute("""
            SELECT COUNT(*) AS total
            FROM public.observations
        """)

        total_before = cur.fetchone()["total"]

print("Observações existentes:", total_before)


# %% Primeira carga Silver
affected_rows = load_silver(
    settings=settings,
    df=df_observations,
)

print("Observações afetadas:", affected_rows)


# %% Conferência dos dados persistidos
with get_db_connection(settings) as conn:
    with conn.cursor() as cur:
        cur.execute(
            """
            SELECT
                series_code,
                reference_date,
                value,
                ingested_at,
                updated_at
            FROM public.observations
            WHERE reference_date BETWEEN %s AND %s
            ORDER BY series_code, reference_date
        """,
            (start_date, end_date),
        )

        df_database = pd.DataFrame(cur.fetchall())

assert len(df_database) == 50

assert df_database["value"].map(lambda value: isinstance(value, Decimal)).all()

assert not df_database.duplicated(subset=["series_code", "reference_date"]).any()

df_database


# %% Quantidade de observações por série
df_database.groupby("series_code").size()


# %% Validação dos valores persistidos
df_expected = df_observations.sort_values(
    ["series_code", "reference_date"]
).reset_index(drop=True)

df_persisted = df_database[["series_code", "reference_date", "value"]].reset_index(
    drop=True
)

pd.testing.assert_frame_equal(
    df_expected,
    df_persisted,
)

logger.info("Valores persistidos correspondem ao RAW.")


# %% Repetição da carga
affected_rows = load_silver(
    settings=settings,
    df=df_observations,
)

assert affected_rows == 0

logger.info("Repetição da carga sem alterações.")


# %% Validação dos timestamps
with get_db_connection(settings) as conn:
    with conn.cursor() as cur:
        cur.execute(
            """
            SELECT
                series_code,
                reference_date,
                value,
                ingested_at,
                updated_at
            FROM public.observations
            WHERE reference_date BETWEEN %s AND %s
            ORDER BY series_code, reference_date
        """,
            (start_date, end_date),
        )

        df_reloaded = pd.DataFrame(cur.fetchall())

pd.testing.assert_frame_equal(
    df_database,
    df_reloaded,
)

logger.info("Valores e timestamps preservados.")


# %% Validação de lote vazio
df_empty = df_observations.iloc[0:0].copy()

affected_rows = load_silver(
    settings=settings,
    df=df_empty,
)

assert affected_rows == 0


# %% Validação de rollback
df_invalid = pd.DataFrame(
    [
        {
            "series_code": 432,
            "reference_date": date(2025, 10, 31),
            "value": Decimal("15.00"),
        },
        {
            "series_code": 999999,
            "reference_date": date(2025, 11, 1),
            "value": Decimal("1.00"),
        },
    ]
)

# Garante que o registro de teste não existe.
with get_db_connection(settings) as conn:
    with conn.cursor() as cur:
        cur.execute(
            """
            SELECT COUNT(*) AS total
            FROM public.observations
            WHERE series_code = 432
              AND reference_date = %s
        """,
            (date(2025, 10, 31),),
        )

        assert cur.fetchone()["total"] == 0

try:
    load_silver(
        settings=settings,
        df=df_invalid,
    )

except psycopg.errors.ForeignKeyViolation:
    logger.info("Violação de FK rejeitada conforme esperado.")

else:
    raise AssertionError("Lote inválido não foi rejeitado.")


# %% Conferência do rollback
with get_db_connection(settings) as conn:
    with conn.cursor() as cur:
        cur.execute(
            """
            SELECT COUNT(*) AS total
            FROM public.observations
            WHERE series_code = 432
              AND reference_date = %s
        """,
            (date(2025, 10, 31),),
        )

        rollback_count = cur.fetchone()["total"]

        cur.execute("""
            SELECT COUNT(*) AS total
            FROM public.observations
        """)

        total_after = cur.fetchone()["total"]

assert rollback_count == 0

assert total_after == 50

logger.info("Rollback validado com sucesso.")

print("Total final de observações:", total_after)

# %%
