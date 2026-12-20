# BCB Data Lab - From Data to Insights

> Learn. Build. Deploy.

![Python](https://img.shields.io/badge/Python-3.13-3776AB?logo=python&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-17-4169E1?logo=postgresql&logoColor=white)
![FastAPI](https://img.shields.io/badge/FastAPI-API-009688?logo=fastapi&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-1.17.2-844FBA?logo=terraform&logoColor=white)
![AWS](https://img.shields.io/badge/AWS-Cloud-FF9900?logo=amazonwebservices&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Environment-2496ED?logo=docker&logoColor=white)
![Status](https://img.shields.io/badge/Status-Validado-success)

O **BCB Data Lab** é um laboratório prático de Engenharia de Dados criado para consolidar fundamentos de pipelines de dados, modelagem relacional, Cloud Computing e Infrastructure as Code (IaC).

O projeto coleta indicadores econômicos do **Banco Central do Brasil (BCB)**, processa séries históricas de Dólar, Selic e IPCA e disponibiliza os dados por meio de uma API REST e um dashboard interativo, com execução local via Docker Compose e infraestrutura AWS provisionada com Terraform.

---

## Como a arquitetura funciona

A solução adota uma arquitetura em três camadas (Medallion Architecture), separando ingestão, processamento e consumo dos dados:

1. **Bronze:** preservação dos dados brutos (JSON) extraídos do Sistema Gerenciador de Séries Temporais (SGS/BCB), utilizando armazenamento local ou Amazon S3.
2. **Silver:** normalização, validação e persistência dos indicadores no PostgreSQL, com cargas históricas e incrementais idempotentes.
3. **Gold:** disponibilização dos dados por meio de views SQL, consumidas pela API REST (FastAPI) e pelo dashboard (Vue.js e Chart.js).

Na AWS, os workloads são executados no **Amazon ECS Fargate**, com o ETL incremental orquestrado diariamente pelo **Amazon EventBridge Scheduler**.

```mermaid
flowchart LR
    A[SGS / BCB] --> B[ETL · ECS Fargate]
    S[EventBridge Scheduler] --> B
    B --> C[Bronze · S3]
    B --> D[Silver · RDS PostgreSQL]
    D --> E[Gold · SQL Views]
    E --> F[FastAPI · ECS Fargate]
    F --> G[Nginx · Dashboard]
    H[Usuário] -->|HTTPS 443| I[ALB + WAF]
    I --> G
```

---

## Modularização e Estrutura

A infraestrutura foi dividida em **2 root modules e 12 child modules**, totalizando 86 recursos AWS gerenciados pelo Terraform no cenário HTTPS:

| Módulo      | Responsabilidade                                                |
| :---------- | :-------------------------------------------------------------- |
| `network`   | VPC, subnets públicas, privadas e isoladas, NAT Gateway e rotas |
| `security`  | Security Groups e isolamento dos workloads                      |
| `storage`   | Bucket S3 privado para a camada Bronze                          |
| `iam`       | Identidades e permissões dos workloads                          |
| `logging`   | CloudWatch Log Group                                            |
| `database`  | Amazon RDS PostgreSQL                                           |
| `secrets`   | Gerenciamento de credenciais com Secrets Manager                |
| `alb`       | Application Load Balancer, Target Group e Listeners             |
| `ecs`       | Cluster Fargate, Task Definitions e serviço Web/API             |
| `scheduler` | Agendamento do ETL incremental                                  |
| `acm`       | Certificado TLS com validação DNS                               |
| `waf`       | Proteção da aplicação e rate limiting                           |

```text
bcb_data_lab/
├── Dockerfile           # Toolbox, Backend, Web e Migration
├── compose.yaml         # Ambiente local de execução
├── compose.dev.yaml     # Configurações de desenvolvimento
├── runbook.md           # Guia operacional (deploy, testes e teardown)
├── config/              # Template de variáveis de ambiente
├── backend/             # Pipeline ETL e API REST
├── database/            # Migrations Flyway e scripts SQL
├── web/                 # Dashboard interativo e Nginx
└── infra/
    ├── registry/        # Repositórios ECR e políticas de retenção
    ├── platform/        # Infraestrutura da aplicação
    └── modules/         # 12 módulos Terraform reutilizáveis
```

---

## Decisões de Engenharia (Segurança & FinOps)

- **Portabilidade:** Dockerfile multi-stage e ambientes isolados, permitindo execução local e na AWS sem instalar dependências diretamente na máquina.
- **Integridade dos dados:** preservação do payload original na Bronze, cargas idempotentes, migrations versionadas e separação das camadas de processamento e consumo.
- **Segurança em profundidade:** workloads em subnets privadas, banco em subnets isoladas, HTTPS com ACM, AWS WAF, acesso ao ALB parametrizável (restrito por IPv4 ou público), credenciais no Secrets Manager e permissões IAM segregadas.
- **Infraestrutura reproduzível:** backend Terraform remoto no S3 com criptografia, versionamento e state locking, mantendo Registry e Platform independentes.
- **Custo consciente:** ETL sob demanda, uma única task Web/API, RDS Single-AZ e um NAT Gateway. A infraestrutura é dimensionada para laboratório e deve ser destruída após os testes.

---

## Homologação

Infraestrutura validada na região `us-east-2` (Dezembro/2026):

- **Provisionamento e Convergência:** 86 recursos AWS gerenciados e `terraform plan` sem alterações (`No changes`).
- **Banco de Dados:** quatro migrations Flyway aplicadas e validadas com sucesso.
- **Pipeline de Dados:** carga histórica de dez anos, com 6.282 registros processados sem falhas e arquivos RAW preservados no S3.
- **Saúde da Aplicação:** Target Group `Healthy`, dashboard acessível via HTTPS e certificado TLS válido.
- **Orquestração:** execução incremental automática validada no cenário HTTP. Scheduler habilitado no cenário HTTPS, com primeira execução automática pendente de confirmação.

O projeto possui escopo educacional, sem garantia de alta disponibilidade e com etapas adicionais de hardening necessárias para produção.

---

## Como executar

Você precisa apenas de **Docker**, **Docker Compose** e **Git** para execução local. Para implantação na AWS, também são necessários uma conta AWS e um domínio com gerenciamento DNS.

Todos os procedimentos de configuração, execução local, provisionamento, homologação, monitoramento e `destroy` estão documentados no **[Runbook Operacional](./runbook.md)**.

---

## Autor

**Luis Alberto Concha Curay** - Portfólio de Engenharia de Dados, Cloud & IaC.

[![GitHub](https://img.shields.io/badge/GitHub-luisconcha-181717?logo=github)](https://github.com/luisconcha/)
[![LinkedIn](https://img.shields.io/badge/LinkedIn-Luis_Alberto-0A66C2)](https://www.linkedin.com/in/luis-alberto-concha-curay/)
