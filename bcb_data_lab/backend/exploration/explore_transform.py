# %% Imports
from datetime import date
from decimal import Decimal

import pandas as pd
from loguru import logger

from settings import BACKEND_DIR, Settings
from logging_config import configure_logging
from transform import read_raw, transform_silver

# %% Configurações
settings = Settings()

configure_logging(settings, "etl")

start_date = date(2025, 11, 1)
end_date = date(2025, 11, 30)

raw_root = BACKEND_DIR / settings.raw_local_path


# %% Localização dos arquivos Bronze
raw_paths = {}

for series_code in (432, 433, 1):
    pattern = f"{start_date:%Y%m%d}_{end_date:%Y%m%d}_*.json"

    files = sorted((raw_root / "sgs" / str(series_code)).rglob(pattern))

    if not files:
        raise FileNotFoundError(
            f"Nenhum arquivo RAW encontrado para SGS {series_code}."
        )

    raw_paths[series_code] = files[-1]

raw_paths


# %% Transformação da Selic
payload_selic = read_raw(raw_paths[432])

df_selic = transform_silver(
    payload=payload_selic,
    series_code=432,
    start_date=start_date,
    end_date=end_date,
)

df_selic


# %% Transformação do IPCA
payload_ipca = read_raw(raw_paths[433])

df_ipca = transform_silver(
    payload=payload_ipca,
    series_code=433,
    start_date=start_date,
    end_date=end_date,
)

df_ipca


# %% Transformação do dólar
payload_usd = read_raw(raw_paths[1])

df_usd = transform_silver(
    payload=payload_usd,
    series_code=1,
    start_date=start_date,
    end_date=end_date,
)

df_usd


# %% Consolidação das três séries
df_observations = pd.concat(
    [df_selic, df_ipca, df_usd],
    ignore_index=True,
)

df_observations = df_observations.sort_values(
    ["series_code", "reference_date"]
).reset_index(drop=True)

df_observations


# %% Inspeção do DataFrame consolidado
df_observations.info()

print("\nTipos dos valores Python:")

for column in df_observations.columns:
    print(column, type(df_observations[column].iloc[0]))


# %% Quantidade de observações por série
df_observations.groupby("series_code").size()


# %% Validação do contrato Silver
assert list(df_observations.columns) == [
    "series_code",
    "reference_date",
    "value",
]

assert len(df_selic) == 30
assert len(df_ipca) == 1
assert len(df_usd) == 19
assert len(df_observations) == 50

assert not df_observations.isna().any().any()

assert not df_observations.duplicated(subset=["series_code", "reference_date"]).any()

assert (
    df_observations["value"]
    .map(lambda value: isinstance(value, Decimal) and value.is_finite())
    .all()
)

assert df_observations["reference_date"].map(lambda value: type(value) is date).all()

logger.info("Contrato Silver validado com sucesso.")


# %% Validação de duplicidades idênticas
payload_duplicate = [
    {"data": "03/11/2025", "valor": "5.3505"},
    {"data": "03/11/2025", "valor": "5.3505"},
]

df_duplicate = transform_silver(
    payload=payload_duplicate,
    series_code=1,
    start_date=start_date,
    end_date=end_date,
)

assert len(df_duplicate) == 1

df_duplicate


# %% Validação de duplicidades conflitantes
payload_conflict = [
    {"data": "03/11/2025", "valor": "5.3505"},
    {"data": "03/11/2025", "valor": "5.9999"},
]

try:
    transform_silver(
        payload=payload_conflict,
        series_code=1,
        start_date=start_date,
        end_date=end_date,
    )

except ValueError as exc:
    logger.info("Conflito rejeitado: {}", exc)

else:
    raise AssertionError("Duplicidade conflitante não rejeitada.")


# %% Validação de IPCA negativo
payload_negative = [
    {"data": "01/11/2025", "valor": "-0.15"},
]

df_negative = transform_silver(
    payload=payload_negative,
    series_code=433,
    start_date=start_date,
    end_date=end_date,
)

assert df_negative["value"].iloc[0] == Decimal("-0.15")

df_negative


# %% Validação de lote vazio
df_empty = transform_silver(
    payload=[],
    series_code=1,
    start_date=start_date,
    end_date=end_date,
)

assert df_empty.empty

df_empty

# %%
