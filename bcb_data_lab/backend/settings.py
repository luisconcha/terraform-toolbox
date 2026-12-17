from pathlib import Path
from typing import Literal

from pydantic import Field, SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict

BACKEND_DIR = Path(__file__).resolve().parent
PROJECT_DIR = BACKEND_DIR.parent
ENV_FILE = PROJECT_DIR / "config" / ".env"


class Settings(BaseSettings):
    # Aplicação
    app_env: Literal["dev", "test", "prod"]
    app_timezone: str

    # PostgreSQL
    postgres_host: str
    postgres_host_port: int = Field(ge=1, le=65535)
    postgres_db: str
    postgres_service_user: str
    postgres_service_password: SecretStr = Field(min_length=1)
    postgres_sslmode: Literal["disable", "prefer", "require", "verify-full"] = "prefer"
    postgres_sslrootcert: Path | None = None

    # Logging
    log_level: Literal["DEBUG", "INFO", "WARNING", "ERROR", "CRITICAL"]
    log_file_enabled: bool
    log_local_path: Path
    log_rotation_time: str
    log_rotation_size: str
    log_retention: str
    log_compression: Literal["zip"]

    # Fonte BCB
    bcb_base_url: str
    bcb_format: Literal["json"]
    bcb_connect_timeout: float = Field(gt=0)
    bcb_read_timeout: float = Field(gt=0)
    bcb_max_retries: int = Field(ge=0)
    bcb_retry_backoff: float = Field(gt=0)

    # Bronze
    raw_storage_type: Literal["local", "s3"]
    raw_local_path: Path
    raw_s3_bucket: str | None = None

    # ETL
    etl_history_years: int = Field(ge=1, le=10)
    etl_overlap_days: int = Field(ge=1, le=365)
    etl_overlap_months: int = Field(ge=1, le=12)

    model_config = SettingsConfigDict(
        env_file=ENV_FILE,
        env_file_encoding="utf-8",
        case_sensitive=False,
        extra="ignore",
        hide_input_in_errors=True,
    )
