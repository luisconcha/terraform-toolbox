import argparse
from datetime import date, datetime, timedelta, timezone
from typing import Literal
from zoneinfo import ZoneInfo

import httpx
import pandas as pd
import psycopg
from botocore.exceptions import BotoCoreError, ClientError
from loguru import logger

from database import get_db_connection
from extract import extract_series
from load import load_silver
from logging_config import configure_logging
from raw import persist_raw
from settings import Settings
from transform import read_raw, transform_silver


def calculate_start_date(
    settings: Settings,
    mode: Literal["historical", "incremental"],
    frequency: str,
    last_reference_date: date | None,
    end_date: date,
) -> date:
    """calcula o início da janela por frequência e modo de execução"""
    if frequency not in ("daily", "monthly"):
        raise ValueError("Frequência não suportada pelo MVP.")

    if mode == "historical" or last_reference_date is None:
        start = (
            pd.Timestamp(end_date) - pd.DateOffset(years=settings.etl_history_years)
        ).date()
        return start.replace(day=1) if frequency == "monthly" else start

    if last_reference_date > end_date:
        raise ValueError("Última referência posterior à data final")

    if frequency == "monthly":
        return (
            pd.Timestamp(last_reference_date.replace(day=1))
            - pd.DateOffset(months=settings.etl_overlap_months - 1)
        ).date()

    return last_reference_date - timedelta(days=settings.etl_overlap_days - 1)


def run_etl(
    settings: Settings,
    mode: Literal["historical", "incremental"],
) -> int:
    """executa o pipeline das séries cadastradas"""

    end_date = datetime.now(ZoneInfo(settings.app_timezone)).date()

    logger.info("ETL iniciado | modo {} | data final {}", mode, end_date)

    # consulta as séries e a cobertura do calendário
    with get_db_connection(settings) as conn:
        with conn.cursor() as cur:
            cur.execute("""
                SELECT
                    s.series_code,
                    s.series_key,
                    s.frequency,
                    MAX(o.reference_date) AS last_reference_date
                FROM public.series AS s
                LEFT JOIN public.observations AS o
                    ON o.series_code = s.series_code
                GROUP BY s.series_code, s.series_key, s.frequency
                ORDER BY s.series_code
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

            stage = "window"

            try:
                series_start_date = calculate_start_date(
                    settings=settings,
                    mode=mode,
                    frequency=item["frequency"],
                    last_reference_date=item["last_reference_date"],
                    end_date=end_date,
                )

                logger.info(
                    "ETL | SGS {} | {} | última referência {} | {} a {}",
                    series_code,
                    series_key,
                    item["last_reference_date"],
                    series_start_date,
                    end_date,
                )

                stage = "calendar"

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
                BotoCoreError,
                ClientError,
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
        "ETL finalizado | modo {} | "
        "{} séries concluídas | {} falhas | "
        "{} normalizados | {} afetados",
        mode,
        total_success,
        total_failed,
        total_normalized,
        total_affected,
    )

    return 1 if total_failed else 0


def main() -> int:
    """inicializa as configurações e executa o ETL"""

    parser = argparse.ArgumentParser(description="ETL BCB Data Lab")
    parser.add_argument(
        "--mode",
        choices=("historical", "incremental"),
        default="incremental",
        help="Modo de execução (padrão: incremental).",
    )
    args = parser.parse_args()

    settings = Settings()

    configure_logging(settings, "etl")

    try:
        return run_etl(settings, args.mode)

    except (psycopg.Error, ValueError, OSError) as exc:
        logger.error(
            "ETL interrompido | {}",
            type(exc).__name__,
        )

        return 1


if __name__ == "__main__":
    raise SystemExit(main())
