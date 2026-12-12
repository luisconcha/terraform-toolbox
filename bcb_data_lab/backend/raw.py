import hashlib
from datetime import date, datetime, timezone
from pathlib import Path

import httpx
from loguru import logger

from settings import BACKEND_DIR, Settings


def persist_raw(
    settings: Settings,
    response: httpx.Response,
    series_code: int,
    start_date: date,
    end_date: date,
    extracted_at: datetime,
) -> Path:
    """persiste o conteúdo original da resposta SGS na camada Bronze"""

    if extracted_at.utcoffset() is None:
        raise ValueError("Timestamp da extração deve possuir timezone.")

    extracted_at = extracted_at.astimezone(timezone.utc)

    payload = response.content
    checksum = hashlib.sha256(payload).hexdigest()

    raw_dir = (
        BACKEND_DIR
        / settings.raw_local_path
        / "sgs"
        / str(series_code)
        / extracted_at.date().isoformat()
    )

    raw_dir.mkdir(parents=True, exist_ok=True)

    filename = (
        f"{start_date:%Y%m%d}_" f"{end_date:%Y%m%d}_" f"{extracted_at:%H%M%S%f}.json"
    )

    payload_path = raw_dir / filename

    # criação exclusiva impede sobrescrita de arquivos existentes
    with payload_path.open("xb") as file:
        file.write(payload)

    logger.info(
        "Bronze | SGS {} | {} bytes | {}",
        series_code,
        len(payload),
        payload_path,
    )

    logger.debug("SHA-256: {}", checksum)

    return payload_path
