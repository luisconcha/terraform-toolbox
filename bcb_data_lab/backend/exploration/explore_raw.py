# %% Imports
import hashlib
import json
from datetime import date, datetime, timezone
from pathlib import Path
from unittest.mock import patch

import httpx
from loguru import logger

from settings import BACKEND_DIR, Settings
from logging_config import configure_logging
from extract import extract_series
from raw import persist_raw

# %% Configurações
settings = Settings()

configure_logging(settings, "etl")

start_date = date(2025, 11, 1)
end_date = date(2025, 11, 30)

# %% extração e persistência Bronze
responses = {}
raw_paths = {}
extraction_times = {}

with httpx.Client(base_url=settings.bcb_base_url) as client:
    for series_code in (432, 433, 1):
        response = extract_series(
            client=client,
            settings=settings,
            series_code=series_code,
            start_date=start_date,
            end_date=end_date,
        )

        extracted_at = datetime.now(timezone.utc)

        raw_path = persist_raw(
            settings=settings,
            response=response,
            series_code=series_code,
            start_date=start_date,
            end_date=end_date,
            extracted_at=extracted_at,
        )

        responses[series_code] = response
        raw_paths[series_code] = raw_path
        extraction_times[series_code] = extracted_at

raw_paths


# %% Validação da integridade
for series_code, raw_path in raw_paths.items():
    original_content = responses[series_code].content
    persisted_content = raw_path.read_bytes()

    assert persisted_content == original_content

    original_checksum = hashlib.sha256(original_content).hexdigest()

    persisted_checksum = hashlib.sha256(persisted_content).hexdigest()

    assert original_checksum == persisted_checksum

    logger.info(
        "SGS {} | integridade validada | {} bytes",
        series_code,
        len(persisted_content),
    )

    print(f"SHA-256: {persisted_checksum}")

# %% Reprocessamento a partir do RAW
for series_code, raw_path in raw_paths.items():
    payload = json.loads(raw_path.read_bytes())

    assert isinstance(payload, list)

    logger.info(
        "SGS {} | {} observações recuperadas do RAW",
        series_code,
        len(payload),
    )

    print(payload[:3])

# %% Validação de sobrescrita
series_code = 432

try:
    persist_raw(
        settings=settings,
        response=responses[series_code],
        series_code=series_code,
        start_date=start_date,
        end_date=end_date,
        extracted_at=extraction_times[series_code],
    )

except FileExistsError:
    logger.info("Sobrescrita bloqueada com sucesso.")

else:
    raise AssertionError("Arquivo RAW foi sobrescrito.")

# %%


# %% Preparação da validação atômica
validation_settings = Settings(raw_local_path=Path("data/validation"))
validation_root = BACKEND_DIR / validation_settings.raw_local_path

source_path = raw_paths[432]
response = httpx.Response(
    status_code=200,
    content=source_path.read_bytes(),
)
extracted_at = datetime.now(timezone.utc)

# %% Publicação atômica
raw_path = persist_raw(
    settings=validation_settings,
    response=response,
    series_code=432,
    start_date=start_date,
    end_date=end_date,
    extracted_at=extracted_at,
)

assert raw_path.exists()
assert raw_path.read_bytes() == response.content
assert not list(raw_path.parent.glob("*.tmp"))

logger.info("Publicação atômica validada.")

# %% Falha simulada na publicação
failure_time = datetime.now(timezone.utc)
before = set(validation_root.rglob("*.json"))

with patch(
    "raw.os.link",
    side_effect=OSError("Falha simulada na publicação."),
):
    try:
        persist_raw(
            settings=validation_settings,
            response=response,
            series_code=432,
            start_date=start_date,
            end_date=end_date,
            extracted_at=failure_time,
        )
    except OSError as exc:
        logger.info("Exceção esperada: {}", exc)
    else:
        raise AssertionError("A falha não foi propagada.")

after = set(validation_root.rglob("*.json"))

assert before == after
assert not list(validation_root.rglob("*.tmp"))

logger.info("Falha controlada e limpeza validadas.")

# %% Proteção contra sobrescrita
try:
    persist_raw(
        settings=validation_settings,
        response=response,
        series_code=432,
        start_date=start_date,
        end_date=end_date,
        extracted_at=extracted_at,
    )
except FileExistsError:
    logger.info("Sobrescrita bloqueada com sucesso.")
else:
    raise AssertionError("Arquivo RAW foi sobrescrito.")

assert raw_path.read_bytes() == response.content
assert not list(validation_root.rglob("*.tmp"))

logger.info("Arquivo original preservado e nenhum temporário residual.")
