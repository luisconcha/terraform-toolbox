# --------------------------------------
# Stage 01 - Toolbox de infraestrutura
# --------------------------------------
FROM ubuntu:24.04 AS toolbox

LABEL org.opencontainers.image.title="BCB Data Lab - Toolbox" \
      org.opencontainers.image.description="Containerized Terraform development environment for BCB Data Lab" \
      org.opencontainers.image.authors="Luis Alberto Concha Curay"

# versões e parâmetros de build
ARG TERRAFORM_VERSION=1.17.2
ARG AWS_CLI_VERSION=2.27.41
ARG TARGETARCH
ARG USER_UID=1000
ARG USER_GID=1000

# dependências do ambiente
RUN apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        unzip \
        git \
        gnupg \
        less \
        openssh-client \
        iputils-ping \
        jq \
        vim && \
    rm -rf /var/lib/apt/lists/*

# instalação do Terraform com verificação de integridade
RUN set -eux; \
    cd /tmp; \
    archive="terraform_${TERRAFORM_VERSION}_linux_${TARGETARCH}.zip"; \
    base_url="https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}"; \
    curl -fsSLO "${base_url}/${archive}"; \
    curl -fsSLO "${base_url}/terraform_${TERRAFORM_VERSION}_SHA256SUMS"; \
    grep "  ${archive}$" "terraform_${TERRAFORM_VERSION}_SHA256SUMS" \
        | sha256sum -c -; \
    unzip "${archive}" -d /usr/local/bin; \
    rm -f "${archive}" "terraform_${TERRAFORM_VERSION}_SHA256SUMS"; \
    terraform version

# instalação do AWS CLI com verificação de assinatura
RUN set -eux; \
    case "${TARGETARCH}" in \
        amd64) aws_arch="x86_64" ;; \
        arm64) aws_arch="aarch64" ;; \
        *) echo "Unsupported architecture: ${TARGETARCH}"; exit 1 ;; \
    esac; \
    cd /tmp; \
    archive="awscli-exe-linux-${aws_arch}-${AWS_CLI_VERSION}.zip"; \
    curl -fsSLO "https://awscli.amazonaws.com/${archive}"; \
    curl -fsSLO "https://awscli.amazonaws.com/${archive}.sig"; \
    export GNUPGHOME="$(mktemp -d)"; \
    gpg --batch --keyserver hkps://keyserver.ubuntu.com \
        --recv-keys FB5DB77FD5C118B80511ADA8A6310ACC4672475C; \
    gpg --batch --verify "${archive}.sig" "${archive}"; \
    unzip -q "${archive}"; \
    ./aws/install; \
    rm -rf /tmp/aws "${archive}" "${archive}.sig" "${GNUPGHOME}"; \
    aws --version

# usuário não privilegiado
RUN if getent passwd ubuntu >/dev/null; then \
        userdel -r ubuntu; \
    fi && \
    if ! getent group "${USER_GID}" >/dev/null; then \
        groupadd --gid "${USER_GID}" developer; \
    fi && \
    useradd --create-home \
        --uid "${USER_UID}" \
        --gid "${USER_GID}" \
        --shell /bin/bash \
        developer && \
    mkdir -p /workspace && \
    chown developer:"${USER_GID}" /workspace

# configurações do ambiente
ENV HOME=/home/developer \
    AWS_PAGER=""

WORKDIR /workspace

USER developer

CMD ["/bin/bash"]

# --------------------------------------
# Stage 02 - Backend (API e ETL)
# --------------------------------------
FROM python:3.13.18-slim-trixie AS backend

LABEL org.opencontainers.image.title="BCB Data Lab - Backend" \
      org.opencontainers.image.description="FastAPI and ETL runtime for BCB Data Lab" \
      org.opencontainers.image.authors="Luis Alberto Concha Curay"

# parâmetros de build
ARG USER_UID=1000
ARG USER_GID=1000

# certificado CA do Amazon RDS
ADD https://truststore.pki.rds.amazonaws.com/global/global-bundle.pem /app/certs/global-bundle.pem

RUN chmod 644 /app/certs/global-bundle.pem

# instalação do UV
COPY --from=ghcr.io/astral-sh/uv:0.13.13 /uv /uvx /usr/local/bin/

# configurações do ambiente
ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    UV_PYTHON_DOWNLOADS=never \
    UV_LINK_MODE=copy \
    UV_NO_DEV=1 \
    UV_CACHE_DIR=/tmp/uv-cache \
    PATH="/app/backend/.venv/bin:${PATH}" \
    HOME=/home/developer

# usuário não privilegiado
RUN groupadd --gid "${USER_GID}" developer && \
    useradd --create-home \
        --uid "${USER_UID}" \
        --gid "${USER_GID}" \
        --shell /bin/bash \
        developer && \
    mkdir -p /app/backend && \
    chown -R developer:"${USER_GID}" /app

WORKDIR /app/backend

USER developer

# instalação das dependências de runtime
COPY --chown=developer:developer \
    backend/.python-version \
    backend/pyproject.toml \
    backend/uv.lock \
    ./

RUN uv sync --locked --no-dev --no-cache

# código fonte do backend
COPY --chown=developer:developer backend/*.py ./

# diretórios de execução
RUN mkdir -p data/raw logs

EXPOSE 8000

CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]


# --------------------------------------
# Stage 03 - Web (Nginx e Frontend)
# --------------------------------------
FROM nginx:1.28-alpine AS web

LABEL org.opencontainers.image.title="BCB Data Lab - Web" \
      org.opencontainers.image.description="Frontend and reverse proxy for BCB Data Lab" \
      org.opencontainers.image.authors="Luis Alberto Concha Curay"

# parâmetros de build
ARG NGINX_CONFIG=nginx.conf

# configuração do Nginx
COPY web/${NGINX_CONFIG} /etc/nginx/conf.d/default.conf

# arquivos estáticos do frontend
COPY web/public/ /usr/share/nginx/html/

EXPOSE 80

# -----------------------------------------
# Stage 04 - Migration (PostgreSQL e Flyway)
# ----------------------------------------
FROM redgate/flyway:13.13.0-alpine AS migration

LABEL org.opencontainers.image.title="BCB Data Lab - Migration" \
      org.opencontainers.image.description="PostgreSQL bootstrap and Flyway migrations for BCB Data Lab" \
      org.opencontainers.image.authors="Luis Alberto Concha Curay"

USER root

# dependências de execução
RUN apk add --no-cache \
        bash \
        postgresql-client \
        ca-certificates \
        curl

# certificado CA do Amazon RDS
RUN mkdir -p /app/certs && \
    curl -fsSL \
        https://truststore.pki.rds.amazonaws.com/global/global-bundle.pem \
        -o /app/certs/global-bundle.pem

ENV POSTGRES_SSLROOTCERT=/app/certs/global-bundle.pem

WORKDIR /app

# scripts administrativos e migrations
COPY database/scripts/*.aws.sql database/scripts/
COPY database/scripts/setup.aws.sh database/scripts/
COPY database/migrations/ database/migrations/

# usuário não privilegiado
RUN addgroup -S developer && \
    adduser -S -G developer developer && \
    chmod +x database/scripts/setup.aws.sh

USER developer

ENTRYPOINT ["/bin/bash", "/app/database/scripts/setup.aws.sh"]
CMD []