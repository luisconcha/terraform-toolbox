# %% Imports
import hashlib
import json
from datetime import date, datetime, timezone

import httpx
from loguru import logger

from settings import Settings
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
