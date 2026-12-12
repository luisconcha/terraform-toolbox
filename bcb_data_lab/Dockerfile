FROM ubuntu:24.04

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