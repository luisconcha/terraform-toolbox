# %% Imports
import sys
from datetime import date, datetime
from zoneinfo import ZoneInfo
from unittest.mock import patch

from loguru import logger

from settings import Settings
from logging_config import configure_logging
from database import get_db_connection
from etl import calculate_start_date, run_etl, main

# %% Configurações
settings = Settings()


# %% Configuração do logging
result = configure_logging(
    settings=settings,
    component="etl",
)

print("Retorno:", result)

logger.info("Logging configurado.")


# %% Execução da função main sem disparar o pipeline
with patch.object(sys, "argv", ["etl.py", "--mode", "incremental"]):

    with patch("etl.run_etl", return_value=0) as mock_run_etl:

        result = main()

        argumentos = mock_run_etl.call_args.args

        settings_recebido = argumentos[0]
        modo_recebido = argumentos[1]

        print("Retorno main():", result)
        print("Quantidade de argumentos:", len(argumentos))

        print("\nPrimeiro argumento:")
        print("Tipo:", type(settings_recebido))
        print("Ambiente:", settings_recebido.app_env)
        print("Histórico:", settings_recebido.etl_history_years)

        print("\nSegundo argumento:")
        print("Tipo:", type(modo_recebido))
        print("Modo:", modo_recebido)

        print("\nTodos os argumentos:")
        print(argumentos)

# %% Parâmetros da exploração
end_date = date(2026, 12, 13)

print("Data final:", end_date)
print("Histórico:", settings.etl_history_years)
print("Overlap diário:", settings.etl_overlap_days)
print("Overlap mensal:", settings.etl_overlap_months)

# %% Histórico diário
start_date = calculate_start_date(
    settings=settings,
    mode="historical",
    frequency="daily",
    last_reference_date=None,
    end_date=end_date,
)

print("Data inicial:", start_date)
print("Data final:", end_date)
print("Tipo do retorno:", type(start_date))

# %% Histórico mensal
start_date = calculate_start_date(
    settings=settings,
    mode="historical",
    frequency="monthly",
    last_reference_date=None,
    end_date=end_date,
)

print("Data inicial:", start_date)
print("Data final:", end_date)

# %% Incremental diário - Selic
last_reference_date = date(2026, 12, 12)

start_date = calculate_start_date(
    settings=settings,
    mode="incremental",
    frequency="daily",
    last_reference_date=last_reference_date,
    end_date=end_date,
)

print("Última referência:", last_reference_date)
print("Overlap:", settings.etl_overlap_days)
print("Data inicial:", start_date)
print("Data final:", end_date)

# %% Incremental mensal - IPCA
last_reference_date = date(2026, 11, 1)

start_date = calculate_start_date(
    settings=settings,
    mode="incremental",
    frequency="monthly",
    last_reference_date=last_reference_date,
    end_date=end_date,
)

print("Última referência:", last_reference_date)
print("Overlap mensal:", settings.etl_overlap_months)
print("Data inicial:", start_date)
print("Data final:", end_date)

# %% Incremental de uma série nova
start_date = calculate_start_date(
    settings=settings,
    mode="incremental",
    frequency="daily",
    last_reference_date=None,
    end_date=end_date,
)

print("Data inicial:", start_date)
print("Data final:", end_date)

# %% execução completa do ETL incremental
result = run_etl(
    settings=settings,
    mode="incremental",
)

print("Retorno do ETL:", result)

# %% execução completa do ETL incremental com 10 tentativas
# for attemp in range(1, 21):
#     print(f"Tentativa {attemp}")
#     result = run_etl(
#         settings=settings,
#         mode="incremental",
#     )


# %% investigando disponibilidade do SGS
import httpx

url = "https://api.bcb.gov.br/dados/serie/bcdata.sgs.1/dados"

params = {
    "formato": "json",
    "dataInicial": "05/12/2026",
    "dataFinal": "13/12/2026",
}

with httpx.Client() as client:
    response = client.get(url, params=params, timeout=60)

    print("URL:", response.url)
    print("Status:", response.status_code)
    print("Content-Type:", response.headers.get("content-type"))
    print("Tempo:", response.elapsed.total_seconds())
    print("Conteúdo:", response.text[:500])

# %%
