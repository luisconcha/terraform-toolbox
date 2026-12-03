# Cloud Lab - From Code to Cloud

> Learn. Build. Deploy.

![Terraform](https://img.shields.io/badge/Terraform-1.17.2-844FBA?logo=terraform&logoColor=white)
![AWS](https://img.shields.io/badge/AWS-Cloud-FF9900?logo=amazonwebservices&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Environment-2496ED?logo=docker&logoColor=white)
![Nginx](https://img.shields.io/badge/Nginx-1.28-009639?logo=nginx&logoColor=white)
![Status](https://img.shields.io/badge/Status-Homologado-success)

O **Cloud Lab** é um laboratório prático de Infrastructure as Code (IaC) criado para consolidar fundamentos de Cloud Computing e Engenharia de Dados na AWS.

O projeto provisiona, de forma 100% declarativa com Terraform, a infraestrutura necessária para rodar uma aplicação web estática no **Amazon ECS Fargate** com **Nginx** - onde a própria interface funciona como documentação interativa da arquitetura que a sustenta.

---

## Como a arquitetura funciona

Para evitar a necessidade de construir, versionar e hospedar imagens Docker customizadas apenas para atualizar conteúdo estático, a solução adota o padrão **Init Container** aliado a gatilhos baseados em hash:

1. **Publicação e detecção de mudança:** O Terraform calcula os hashes `SHA-256` dos arquivos locais e os envia para um bucket **S3 privado**. Se algum arquivo mudar, o hash global é recalculado e dispara automaticamente uma nova revisão da _Task Definition_ (Rolling Deployment no ECS), preservando rede e Load Balancer.
2. **Execução da Task (Fargate):**
   - `web-init (AWS CLI)`: baixa os artefatos do S3 para um volume compartilhado e encerra (`Exit Code 0`).
   - `nginx (1.28-alpine)`: sobe somente após o sucesso do container auxiliar e serve a aplicação em modo somente leitura na porta 80 atrás de um **Application Load Balancer**.

```mermaid
flowchart LR
    A[Código Local] -->|Terraform + SHA-256| B[S3 Privado]
    B -->|Init Container| C[Volume Compartilhado]
    C --> D[Nginx · ECS Fargate]
    E[Visitantes] -->|HTTP 80| F[ALB] --> D
```

---

## Modularização e Estrutura

A infraestrutura foi dividida em **7 módulos independentes** (totalizando 36 recursos AWS provisionados) para isolar responsabilidades e facilitar o reuso:

| Módulo     | Responsabilidade                                                  | Recursos |
| :--------- | :---------------------------------------------------------------- | :------: |
| `network`  | VPC, 2 subnets públicas (multi-AZ), Internet Gateway e rotas      |    8     |
| `security` | Security Groups (tráfego restrito ao ALB)                         |    6     |
| `storage`  | Bucket S3 privado, criptografia AES256 e upload de artefatos      |    8     |
| `iam`      | Separação entre _Execution Role_ e _Task Role_ (menor privilégio) |    7     |
| `logging`  | CloudWatch Log Group (retenção configurável)                      |    1     |
| `alb`      | Application Load Balancer, Target Group e Listener                |    3     |
| `ecs`      | Cluster Fargate, Task Definition (0.25 vCPU / 512 MiB) e Service  |    3     |

```text
cloud_lab/
├── Dockerfile           # Ambiente isolado de desenvolvimento (Terraform + AWS CLI)
├── runbook.md           # Guia operacional passo a passo (deploy, testes e teardown)
├── config/              # Template de variáveis de ambiente (vars.env.example)
├── web/                 # Aplicação estática (HTML5, Bootstrap 5.3, JS Vanilla e SVG)
└── infra/               # Root module + 7 child modules em infra/modules/
```

---

## Decisões de Engenharia (Segurança & FinOps)

- **Zero exposição desnecessária:** Bucket S3 com _Block Public Access_, volume montado em `readonly` no Nginx e container de desenvolvimento rodando com usuário não privilegiado.
- **Custo enxuto de laboratório:** Sem NAT Gateway, sem registry privado (ECR) e com uma única task Fargate dimensionada no mínimo (`0.25 vCPU`), projetada para ser destruída logo após os testes. _(Nota: mesmo no AWS Free Plan, ALB, Fargate e IPv4 público podem consumir créditos)._
- **Escopo consciente:** Por ser um laboratório demonstrativo sem dados sensíveis, o tráfego usa HTTP (porta 80). Em produção, o próximo passo natural seria adicionar HTTPS/TLS, subnets privadas, backend remoto para o `tfstate` e pipeline CI/CD.

---

## Homologação

Infraestrutura validada de ponta a ponta na região `us-east-2` (Dezembro/2026):

- **Provisionamento e Convergência:** 36/36 recursos criados com sucesso e `terraform plan` zerado (`No changes`) após execução.
- **Deploy Incremental:** Alteração de conteúdo detectada via hash aplicou apenas o delta necessário (`1 added, 2 changed, 1 destroyed`), mantendo 33 recursos intactos.
- **Saúde da Aplicação:** Container auxiliar finalizado com `Exit Code 0`, Target Group `Healthy` e 15/15 testes funcionais aprovados.

---

## Como executar

Você precisa apenas de **Docker**, **Git** e uma **conta AWS** (não é necessário instalar Terraform ou AWS CLI na sua máquina).

Todos os comandos de build do ambiente, autenticação, `plan/apply`, validação e `destroy` estão documentados no **[Runbook Operacional](./runbook.md)**.

---

## Autor

**Luis Alberto Concha Curay** - Portfólio de Engenharia de Dados, Cloud & IaC.

[![GitHub](https://img.shields.io/badge/GitHub-luisconcha-181717?logo=github)](https://github.com/luisconcha/)
[![LinkedIn](https://img.shields.io/badge/LinkedIn-Luis_Alberto-0A66C2)](https://www.linkedin.com/in/luis-alberto-concha-curay/)
