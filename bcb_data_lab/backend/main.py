from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

import psycopg
from fastapi import FastAPI, HTTPException
from loguru import logger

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
