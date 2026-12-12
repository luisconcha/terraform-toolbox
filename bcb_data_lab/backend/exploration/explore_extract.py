# %% Imports
from datetime import date, datetime, timedelta
from zoneinfo import ZoneInfo

import httpx
from loguru import logger

from settings import Settings
from logging_config import configure_logging
from extract import extract_series

# %% Configurações
settings = Settings()

configure_logging(settings, "etl")

start_date = date(2025, 11, 1)
end_date = date(2025, 11, 30)

# %% SGS 432 - Meta Selic
with httpx.Client(base_url=settings.bcb_base_url) as client:
    response_selic = extract_series(
        client=client,
        settings=settings,
        series_code=432,
        start_date=start_date,
        end_date=end_date,
    )

payload_selic = response_selic.json()

print("HTTP:", response_selic.status_code)
print("Observações:", len(payload_selic))

payload_selic[:5]

# %% SGS 433 - IPCA mensal
with httpx.Client(base_url=settings.bcb_base_url) as client:
    response_ipca = extract_series(
        client=client,
        settings=settings,
        series_code=433,
        start_date=start_date,
        end_date=end_date,
    )

payload_ipca = response_ipca.json()

print("HTTP:", response_ipca.status_code)
print("Observações:", len(payload_ipca))

payload_ipca

# %% SGS 1 - Dólar venda
with httpx.Client(base_url=settings.bcb_base_url) as client:
    response_usd = extract_series(
        client=client,
        settings=settings,
        series_code=1,
        start_date=start_date,
        end_date=end_date,
    )

payload_usd = response_usd.json()

print("HTTP:", response_usd.status_code)
print("Observações:", len(payload_usd))

payload_usd[:5]

# %% Validação das três séries
responses = {
    432: response_selic,
    433: response_ipca,
    1: response_usd,
}

for series_code, response in responses.items():
    payload = response.json()

    assert response.status_code == 200
    assert isinstance(payload, list)
    assert payload, f"SGS {series_code} sem observações."

    assert all(
        isinstance(record, dict) and "data" in record and "valor" in record
        for record in payload
    )

    logger.info(
        "SGS {} validado | {} observações",
        series_code,
        len(payload),
    )

# %% Validação de data futura
today = datetime.now(ZoneInfo(settings.app_timezone)).date()
tomorrow = today + timedelta(days=1)

with httpx.Client(base_url=settings.bcb_base_url) as client:
    try:
        extract_series(
            client=client,
            settings=settings,
            series_code=432,
            start_date=today,
            end_date=tomorrow,
        )

    except ValueError as exc:
        logger.info("Validação de data futura: {}", exc)

    else:
        raise AssertionError("Data futura não foi bloqueada.")

# %%
