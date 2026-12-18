import json
from datetime import date
from decimal import Decimal, InvalidOperation
from pathlib import Path

import boto3
import pandas as pd
from loguru import logger


def read_raw(raw_path: Path | str) -> list:
    """lê e valida a estrutura dos dados Bronze"""

    # leitura no Amazon S3
    if isinstance(raw_path, str):
        bucket, key = raw_path.removeprefix("s3://").split("/", 1)

        s3 = boto3.client("s3")

        response = s3.get_object(
            Bucket=bucket,
            Key=key,
        )

        with response["Body"] as body:
            content = body.read()

    # leitura no filesystem local
    else:
        content = raw_path.read_bytes()

    payload = json.loads(content)

    if not isinstance(payload, list):
        raise ValueError("Estrutura inválida do payload Bronze")

    logger.info(
        "Bronze | {} observações recuperadas | {}",
        len(payload),
        raw_path,
    )

    return payload


def transform_silver(
    payload: list,
    series_code: int,
    start_date: date,
    end_date: date,
) -> pd.DataFrame:
    """Normaliza as observações conforme o contrato Silver"""

    if type(series_code) is not int or not 0 < series_code <= 2**31 - 1:
        raise ValueError("Código SGS inválido.")

    if start_date > end_date:
        raise ValueError("Intervalo de datas inválido.")

    if not isinstance(payload, list):
        raise ValueError("Estrutura inválida do payload Bronze.")

    # Valida a estrutura dos registros.
    for position, record in enumerate(payload):
        if not isinstance(record, dict):
            raise ValueError(f"Registro inválido na posição {position}.")

        if not isinstance(record.get("data"), str):
            raise ValueError(f"Data inválida na posição {position}.")

        if not isinstance(record.get("valor"), str):
            raise ValueError(f"Valor inválido na posição {position}.")

    # cria o DF com os campos necessários
    df = pd.DataFrame(payload, columns=["data", "valor"])

    df = df.rename(
        columns={
            "data": "reference_date",
            "valor": "value",
        }
    )

    # converte e valida as datas
    dates = pd.to_datetime(
        df["reference_date"],
        format="%d/%m/%Y",
        errors="raise",
    )

    if not dates.dt.strftime("%d/%m/%Y").eq(df["reference_date"]).all():
        raise ValueError("Formato de data inválido.")

    df["reference_date"] = dates.dt.date

    if (
        not df["reference_date"]
        .between(
            start_date,
            end_date,
        )
        .all()
    ):
        raise ValueError("Existem datas fora do intervalo solicitado")

    # preserva a precisão decimal dos valores
    try:
        df["value"] = df["value"].map(Decimal)
    except (InvalidOperation, ValueError) as exc:
        raise ValueError("Existem valores numéricos inválidos.") from exc

    if not df["value"].map(lambda value: value.is_finite()).all():
        raise ValueError("Existem valores numéricos não finitos.")

    # identifica valores conflitantes para a mesma data
    conflicts = df.groupby("reference_date")["value"].nunique().gt(1)

    if conflicts.any():
        raise ValueError("Existem valores conflitantes para a mesma data")

    # remove duplicidades idênticas
    df = df.drop_duplicates(subset=["reference_date", "value"])

    duplicates = len(payload) - len(df)

    # acrescenta o código da série e organiza a saída
    df.insert(0, "series_code", series_code)

    df = df.sort_values("reference_date").reset_index(drop=True)

    if duplicates:
        logger.warning(
            "Silver | SGS {} | {} duplicidades removidas",
            series_code,
            duplicates,
        )

    logger.info(
        "Silver | SGS {} | {} extraídos | {} normalizados | {} duplicados",
        series_code,
        len(payload),
        len(df),
        duplicates,
    )

    return df
