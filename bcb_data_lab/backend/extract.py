import math
import time
from datetime import date, datetime, timezone
from email.utils import parsedate_to_datetime
from json import JSONDecodeError
from zoneinfo import ZoneInfo

import httpx
from loguru import logger

from settings import Settings

RETRYABLE_STATUS = {429, 500, 502, 503, 504}


def retry_delay(
    response: httpx.Response | None,
    backoff: float,
) -> float:
    """Calcula o tempo de espera respeitando Retry-After quando presente e válido

    Aceita `Retry-After` em segundos ou data HTTP, aplicando `backoff` como piso
    mínimo caso o header esteja ausente, inválido ou menor que o backoff
    """

    if response is None:
        return backoff

    retry_after = response.headers.get("Retry-After")

    if not retry_after:
        return backoff

    try:
        seconds = float(retry_after)

        if not math.isfinite(seconds):
            return backoff

        return max(backoff, seconds)

    except ValueError:
        try:
            retry_at = parsedate_to_datetime(retry_after)
            seconds = (retry_at - datetime.now(timezone.utc)).total_seconds()

            return max(backoff, seconds)

        except (ValueError, TypeError, OverflowError):
            return backoff


def extract_series(
    client: httpx.Client,
    settings: Settings,
    series_code: int,
    start_date: date,
    end_date: date,
) -> httpx.Response:
    """Extrai uma série temporal do SGS/BCB para um intervalo de datas com retry

    Retorna `httpx.Response` bruto para preservar o payload original na Bronze
    e facilitar auditoria e rastreabilidade de requisição
    """

    if series_code <= 0:
        raise ValueError("Código SGS inválido")

    if start_date > end_date:
        raise ValueError("Data inicial superior à data final")

    today = datetime.now(ZoneInfo(settings.app_timezone)).date()

    if end_date > today:
        raise ValueError("A data final não pode ser futura")

    endpoint = f"/dados/serie/bcdata.sgs.{series_code}/dados"

    params = {
        "formato": settings.bcb_format,
        "dataInicial": start_date.strftime("%d/%m/%Y"),
        "dataFinal": end_date.strftime("%d/%m/%Y"),
    }

    timeout = httpx.Timeout(
        settings.bcb_read_timeout,
        connect=settings.bcb_connect_timeout,
    )

    for attempt in range(settings.bcb_max_retries + 1):
        response = None

        try:
            response = client.get(
                endpoint,
                params=params,
                timeout=timeout,
            )

            response.raise_for_status()

        except (
            httpx.TimeoutException,
            httpx.NetworkError,
            httpx.HTTPStatusError,
        ) as exc:
            error_type = type(exc).__name__

            status_code = response.status_code if response is not None else None

            retry_after = (
                response.headers.get("Retry-After") if response is not None else None
            )

            if isinstance(exc, httpx.HTTPStatusError):
                if exc.response.status_code not in RETRYABLE_STATUS:
                    logger.error(
                        "SGS {} | tentativa {} | falha não recuperável | "
                        "{} | HTTP {}",
                        series_code,
                        attempt + 1,
                        error_type,
                        status_code,
                    )

                    raise

            if attempt == settings.bcb_max_retries:
                logger.error(
                    "SGS {} | tentativa {} | retries esgotados | "
                    "{} | HTTP {} | Retry-After={!r}",
                    series_code,
                    attempt + 1,
                    error_type,
                    status_code,
                    retry_after,
                )

                raise

            backoff = settings.bcb_retry_backoff * 2**attempt
            delay = retry_delay(response, backoff)

            logger.warning(
                "SGS {} | tentativa {} falhou | {} | HTTP {} | "
                "Retry-After={!r} | retry em {:.1f}s",
                series_code,
                attempt + 1,
                error_type,
                status_code,
                retry_after,
                delay,
            )

            time.sleep(delay)
            continue

        try:
            payload = response.json()

        except (JSONDecodeError, UnicodeDecodeError):
            logger.error(
                "SGS {} | resposta JSON inválida | HTTP {} | "
                "Content-Type={!r} | {} bytes",
                series_code,
                response.status_code,
                response.headers.get("Content-Type"),
                len(response.content),
            )

            raise

        if not isinstance(payload, list):
            raise ValueError("Resposta SGS fora do formato esperado.")

        logger.info(
            "SGS {} | {} a {} | HTTP {} | {} observações",
            series_code,
            start_date,
            end_date,
            response.status_code,
            len(payload),
        )

        return response

    raise RuntimeError(f"Falha ao extrair SGS {series_code}.")
