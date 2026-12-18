import logging
import sys
from typing import Literal

from loguru import logger

from settings import BACKEND_DIR, Settings

LOG_FORMAT = (
    "{time:YYYY-MM-DD HH:mm:ss.SSS!UTC} | "
    "{level: <8} | "
    "{name}:{function}:{line} | "
    "{message}"
)


class InterceptHandler(logging.Handler):
    """encaminha logs convencionais para o Loguru"""

    def emit(self, record: logging.LogRecord) -> None:
        try:
            level = logger.level(record.levelname).name
        except ValueError:
            level = record.levelno

        logger.opt(
            exception=record.exc_info,
        ).log(
            level,
            "{} | {}",
            record.name,
            record.getMessage(),
        )


def configure_logging(
    settings: Settings,
    component: Literal["api", "etl"],
) -> None:
    # remove a configuração padrão do Loguru
    logger.remove()

    # console: desenvolvimento local e CloudWatch na AWS
    logger.add(
        sys.stdout,
        level=settings.log_level,
        format=LOG_FORMAT,
        backtrace=False,
        diagnose=False,
    )

    # arquivos de log opcionais
    if settings.log_file_enabled:
        log_path = BACKEND_DIR / settings.log_local_path
        log_path.mkdir(parents=True, exist_ok=True)

        logger.add(
            log_path / f"{component}.log",
            level=settings.log_level,
            format=LOG_FORMAT,
            rotation=[
                settings.log_rotation_time,
                settings.log_rotation_size,
            ],
            retention=settings.log_retention,
            compression=settings.log_compression,
            encoding="utf-8",
            backtrace=False,
            diagnose=False,
        )

    # Integra os logs nativos do Uvicorn
    if component == "api":
        handler = InterceptHandler()

        for name in ("uvicorn", "uvicorn.error", "uvicorn.access"):
            uvicorn_logger = logging.getLogger(name)
            uvicorn_logger.handlers = [handler]
            uvicorn_logger.setLevel(settings.log_level)
            uvicorn_logger.propagate = False
