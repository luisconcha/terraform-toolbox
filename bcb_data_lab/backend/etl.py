from datetime import datetime, timezone
from zoneinfo import ZoneInfo

import httpx
import pandas as pd
import psycopg
from loguru import logger

from database import get_db_connection
from extract import extract_series
from load import load_silver
from logging_config import configure_logging
from raw import persist_raw
from settings import Settings
from transform import read_raw, transform_silver


def run_historical(settings: Settings) -> int:
    """executa a carga histórica das séries cadastradas"""

    end_date = datetime.now(ZoneInfo(settings.app_timezone)).date()

    start_date = (
        pd.Timestamp(end_date) - pd.DateOffset(years=settings.etl_history_years)
    ).date()

    logger.info(
        "ETL histórico iniciado | {} anos | {} a {}",
        settings.etl_history_years,
        start_date,
        end_date,
    )

    # consulta as séries e a cobertura do calendário
    with get_db_connection(settings) as conn:
        with conn.cursor() as cur:
            cur.execute("""
                SELECT
                    series_code,
                    series_key,
                    frequency
                FROM public.series
                ORDER BY series_code
            """)

            series = cur.fetchall()

            cur.execute("""
                SELECT
                    MIN(calendar_date) AS min_date,
                    MAX(calendar_date) AS max_date
                FROM public.calendar
            """)

            calendar = cur.fetchone()

    if not series:
        raise ValueError("Nenhuma série cadastrada.")

    if calendar["min_date"] is None:
        raise ValueError("Calendário não populado.")

    total_success = 0
    total_failed = 0
    total_normalized = 0
    total_affected = 0

    # reutiliza o cliente HTTP durante toda a execução
    with httpx.Client(base_url=settings.bcb_base_url) as client:

        for item in series:
            series_code = item["series_code"]
            series_key = item["series_key"]

            series_start_date = start_date

            if item["frequency"] == "monthly":
                series_start_date = start_date.replace(day=1)

            logger.info(
                "ETL | SGS {} | {} | {} a {}",
                series_code,
                series_key,
                series_start_date,
                end_date,
            )

            stage = "calendar"

            try:
                if not (
                    calendar["min_date"]
                    <= series_start_date
                    <= end_date
                    <= calendar["max_date"]
                ):
                    raise ValueError("Intervalo fora da cobertura do calendário")

                stage = "extract"

                response = extract_series(
                    client=client,
                    settings=settings,
                    series_code=series_code,
                    start_date=series_start_date,
                    end_date=end_date,
                )

                extracted_at = datetime.now(timezone.utc)

                stage = "raw"

                raw_path = persist_raw(
                    settings=settings,
                    response=response,
                    series_code=series_code,
                    start_date=series_start_date,
                    end_date=end_date,
                    extracted_at=extracted_at,
                )

                stage = "transform"

                payload = read_raw(raw_path)

                df = transform_silver(
                    payload=payload,
                    series_code=series_code,
                    start_date=series_start_date,
                    end_date=end_date,
                )

                stage = "load"

                affected_rows = load_silver(
                    settings=settings,
                    df=df,
                )

            except (
                httpx.HTTPError,
                psycopg.Error,
                OSError,
                ValueError,
            ) as exc:
                total_failed += 1

                logger.error(
                    "ETL | SGS {} | etapa {} | falha {}",
                    series_code,
                    stage,
                    type(exc).__name__,
                )

                continue

            total_success += 1
            total_normalized += len(df)
            total_affected += affected_rows

            logger.info(
                "ETL | SGS {} | concluído | " "{} normalizados | {} afetados",
                series_code,
                len(df),
                affected_rows,
            )

    logger.info(
        "ETL histórico finalizado | "
        "{} séries concluídas | {} falhas | "
        "{} normalizados | {} afetados",
        total_success,
        total_failed,
        total_normalized,
        total_affected,
    )

    return 1 if total_failed else 0


def main() -> int:
    """inicializa as configurações e executa o ETL"""

    settings = Settings()

    configure_logging(settings, "etl")

    try:
        return run_historical(settings)

    except (psycopg.Error, ValueError, OSError) as exc:
        logger.error(
            "ETL interrompido | {}",
            type(exc).__name__,
        )

        return 1


if __name__ == "__main__":
    raise SystemExit(main())
