from collections.abc import Iterator
from contextlib import contextmanager

import psycopg
from psycopg.rows import DictRow, dict_row

from settings import Settings


@contextmanager
def get_db_connection(
    settings: Settings,
) -> Iterator[psycopg.Connection[DictRow]]:
    """Gerencia o ciclo de vida da conexão PostgreSQL"""
    with psycopg.connect(
        host=settings.postgres_host,
        port=settings.postgres_host_port,
        dbname=settings.postgres_db,
        user=settings.postgres_service_user,
        password=settings.postgres_service_password.get_secret_value(),
        sslmode=settings.postgres_sslmode,
        sslrootcert=settings.postgres_sslrootcert,
        connect_timeout=10,
        row_factory=dict_row,
    ) as conn:
        yield conn
