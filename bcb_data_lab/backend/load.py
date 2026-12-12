import pandas as pd
from loguru import logger

from database import get_db_connection
from settings import Settings

UPSERT_SQL = """
    INSERT INTO public.observations (
        series_code,
        reference_date,
        value
    )
    VALUES (%s, %s, %s)
    ON CONFLICT (series_code, reference_date)
    DO UPDATE SET
        value = EXCLUDED.value,
        updated_at = CURRENT_TIMESTAMP
    WHERE observations.value IS DISTINCT FROM EXCLUDED.value
"""


def load_silver(
    settings: Settings,
    df: pd.DataFrame,
) -> int:
    """persiste as observações normalizadas na camada Silver"""

    required_columns = [
        "series_code",
        "reference_date",
        "value",
    ]

    if list(df.columns) != required_columns:
        raise ValueError("DataFrame incompatível com o contrato Silver.")

    if df.empty:
        logger.info("Silver | lote vazio | nenhuma carga realizada.")
        return 0

    rows = [
        (int(series_code), reference_date, value)
        for series_code, reference_date, value in df.itertuples(index=False, name=None)
    ]

    with get_db_connection(settings) as conn:
        with conn.cursor() as cur:
            cur.executemany(UPSERT_SQL, rows)
            affected_rows = cur.rowcount

    logger.info(
        "Silver | {} recebidos | {} afetados | {} inalterados",
        len(rows),
        affected_rows,
        len(rows) - affected_rows,
    )

    return affected_rows
