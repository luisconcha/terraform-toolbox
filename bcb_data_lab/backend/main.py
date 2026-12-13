from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

import psycopg
from fastapi import FastAPI, HTTPException, Query
from loguru import logger

from datetime import date
from typing import Annotated
from database import get_db_connection
from logging_config import configure_logging
from settings import Settings

settings = Settings()


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncIterator[None]:
    """Gerencia o ciclo de vida da aplicação"""
    configure_logging(settings, "api")

    logger.info("API BCB Data Lab iniciada.")

    try:
        yield
    finally:
        logger.info("API BCB Data Lab finalizada.")


app = FastAPI(
    title="BCB Data Lab",
    description="API de indicadores econômicos do Banco Central do Brasil",
    version="1.0.0",
    lifespan=lifespan,
)


@app.get("/api/health", tags=["Health"])
def health() -> dict[str, str]:
    """Verifica a disponivildiade da aplicação"""
    return {"status": "ok"}


@app.get("/api/ready", tags=["Health"])
def readiness() -> dict[str, str]:
    """Verifica a disponibilidade do PostgreSQL"""
    try:
        with get_db_connection(settings) as conn:
            with conn.cursor() as cur:
                cur.execute("SELECT 1")
                cur.fetchone()

    except psycopg.Error:
        logger.error("PostgreSQL indisponível.")

        raise HTTPException(
            status_code=503,
            detail="Database unavailable",
        ) from None

    return {
        "status": "ready",
        "database": "connected",
    }


@app.get("/api/indicators/latest", tags=["Indicators"])
def latest_indicators() -> list[dict]:
    """Recupera a última observação disponível de cada indicador"""
    query = """ 
        SELECT
            series_code,
            series_key,
            series_name,
            description,
            unit,
            frequency,
            reference_date,
            value,
            updated_at
        FROM public.vw_latest_indicators
        ORDER BY series_code
    """

    try:
        with get_db_connection(settings) as conn:
            with conn.cursor() as cur:
                cur.execute(query)
                indicators = cur.fetchall()

    except psycopg.Error as exc:
        logger.error(
            "Falha ao consultar últimos indicadores | {}",
            type(exc).__name__,
        )

        raise HTTPException(
            status_code=500,
            detail="Unable to retrieve latest indicators",
        ) from None

    logger.info(
        "Últimos indicadores recuperados | {} registros",
        len(indicators),
    )

    return indicators


@app.get("/api/indicators/history", tags=["Indicators"])
def indicator_history(
    series_code: Annotated[int, Query(gt=0)],
    start_date: date,
    end_date: date,
) -> list[dict]:
    """Recupera o histórico de um indicador para um intervalo de datas"""

    if start_date > end_date:
        raise HTTPException(
            status_code=422,
            detail="Start date must not be greater than end date",
        )

    query = """
        SELECT
            series_code,
            series_key,
            series_name,
            unit,
            frequency,
            reference_date,
            value
        FROM public.vw_indicator_history
        WHERE series_code = %s
            AND reference_date BETWEEN %s AND %s
        ORDER BY reference_date
    """

    try:
        with get_db_connection(settings) as conn:
            with conn.cursor() as cur:
                cur.execute(
                    query,
                    (series_code, start_date, end_date),
                )

                observations = cur.fetchall()

    except psycopg.Error as exc:
        logger.error(
            "Falha ao consultar histórico | SGS {} | {}",
            series_code,
            type(exc).__name__,
        )

        raise HTTPException(
            status_code=500,
            detail="Unable to retrieve indicator history",
        ) from None

    logger.info(
        "Histórico recuperado | SGS {} | {} a {} | {} registros",
        series_code,
        start_date,
        end_date,
        len(observations),
    )

    return observations
