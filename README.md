# Terraform Toolbox

> Infrastructure as Code (IaC) para Cloud Computing, Engenharia de Dados e ETL.

![Terraform](https://img.shields.io/badge/Terraform-IaC-844FBA?logo=terraform&logoColor=white)
![AWS](https://img.shields.io/badge/AWS-Cloud-FF9900?logo=amazonwebservices&logoColor=white)
![Azure](https://img.shields.io/badge/Azure-Cloud-0078D4?logo=microsoftazure&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Reproducible-2496ED?logo=docker&logoColor=white)
![Data Engineering](https://img.shields.io/badge/Data_Engineering-ETL_%26_Lakehouse-0EA5E9)

Repositório central de laboratórios e módulos práticos de **Infrastructure as Code (IaC)** desenvolvidos com Terraform, com foco em provisionamento automatizado, arquiteturas de dados, pipelines ETL, segurança e controle de custos (FinOps).

Cada diretório representa um projeto independente, documentado e validado de ponta a ponta com seu próprio `README.md` arquitetural e `runbook.md` operacional.

---

## Catálogo de Projetos

| Projeto                                      | Cloud / Stack                                                     | Arquitetura & Objetivo                                                                                                                                                                       |   Status    |
| :------------------------------------------- | :---------------------------------------------------------------- | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | :---------: |
| **[Cloud Lab](./cloud_lab/README.md)**       | AWS - Terraform - ECS Fargate - ALB - S3 - Docker - Nginx         | Provisionamento modular com padrão _Init Container_ e deploy automatizado via detecção de hash `SHA-256`.                                                                                    | Homologado  |
| **[BCB Data Lab](./bcb_data_lab/README.md)** | AWS - Terraform - Docker - Python - PostgreSQL - FastAPI - Vue.js | Pipeline ETL de indicadores econômicos do Banco Central, arquitetura Bronze, Silver e Gold, infraestrutura modular, processamento automatizado e disponibilização via API e dashboard HTTPS. | Homologado  |
| _Em breve_                                   | -----------                                                       | -----------                                                                                                                                                                                  | _Planejado_ |

---

## Padrões adotados nos laboratórios

- **Modularização:** Separação clara de responsabilidades por domínio (rede, segurança, identidade, armazenamento, computação e observabilidade).
- **Ambientes isolados:** Execução do Terraform e CLIs cloud via containers Docker reproduzíveis, sem poluir o sistema operacional local.
- **Segurança por padrão:** Princípio do menor privilégio em IAM, bloqueio de acesso público em buckets e exclusão rigorosa de `tfstate`, `.tfvars` e credenciais do controle de versão.
- **Mentalidade FinOps:** Dimensionamento enxuto para homologação e procedimentos explícitos de `teardown` em todos os runbooks.

---

## Como navegar

1. Acesse o diretório do laboratório desejado (ex.: [`cloud_lab/`](./cloud_lab/)).
2. Leia o **`README.md`** local para entender a arquitetura e as decisões técnicas.
3. Siga o **`runbook.md`** para subir o ambiente Docker, provisionar os recursos, executar os testes de validação e destruir a infraestrutura ao final.

---

## Disclaimer

Este repositório possui finalidade educacional e de portfólio técnico.

Configurações, permissões, custos e recursos de infraestrutura devem ser avaliados para cada ambiente antes de qualquer implantação. Mesmo em planos gratuitos (_Free Tier / Free Plan_), serviços como Load Balancers, computação gerenciada e endereços IPv4 públicos podem consumir créditos ou gerar cobranças.

---

## Autor

**Luis Alberto Concha Curay** - Portfólio de Engenharia de Dados, Cloud & IaC.

[![GitHub](https://img.shields.io/badge/GitHub-luisconcha-181717?logo=github)](https://github.com/luisconcha/)
[![LinkedIn](https://img.shields.io/badge/LinkedIn-Luis_Alberto-0A66C2)](https://www.linkedin.com/in/luis-alberto-concha-curay/)
