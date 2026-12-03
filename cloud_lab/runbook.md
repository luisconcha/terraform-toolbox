# Cloud Lab - Runbook Operacional

Guia prático de operação do **Cloud Lab**: preparação do ambiente Docker, provisionamento Terraform, homologação ponta a ponta, atualização via hash SHA-256 e teardown.

> Para visão arquitetural e decisões de engenharia, consulte o [README](./README.md).  
> **Nota FinOps:** Mesmo no AWS Free Plan, ALB, Fargate e IPv4 público podem consumir créditos. Destrua o ambiente ao finalizar os testes.

---

## 1. Ambiente de Desenvolvimento

Os comandos desta seção rodam no **host** (Linux ou WSL2) a partir da raiz `terraform-toolbox cloud_lab`. Você só precisa de **Docker**, **Git** e uma **conta AWS**.

### Clonar o repositório

```bash
git clone https://github.com/luisconcha/terraform-toolbox.git
cd terraform-toolbox/cloud_lab
```

### Build e inicialização do container

```bash
# 1. Build da imagem (Ubuntu 24.04 + Terraform 1.17.2 + AWS CLI 2.27.41)
docker build \
  --build-arg USER_UID="$(id -u)" \
  --build-arg USER_GID="$(id -g)" \
  -t terraform-image:cloud-lab .

# 2. Subir container persistente com bind mount do workspace
docker run -dit \
  --name terraform-cloud-lab \
  --mount type=bind,source="$(pwd)",target=/workspace \
  -w /workspace \
  terraform-image:cloud-lab bash

# 3. Acessar o diretório Terraform dentro do container
docker exec -it -w /workspace/infra terraform-cloud-lab bash
```

(Para retomar sessões futuras sem reconstruir a imagem: `docker start terraform-cloud-lab && docker exec -it -w /workspace/infra terraform-cloud-lab bash`)

### Autenticação AWS e configuração inicial

Dentro do container (`/workspace/infra`):

```bash
# Configurar credenciais (preferencialmente temporárias) e validar identidade
aws configure
aws sts get-caller-identity --region us-east-2

# Gerar arquivo local de variáveis da aplicação (não versionado)
cp -n ../config/vars.env.example ../config/vars.env
```

> **Personalização (opcional):** Para sobrescrever defaults de `infra/variables.tf` (`prefix = "lacc"`, `aws_region = "us-east-2"`, `task_cpu = 256`, `task_memory = 512`), crie um arquivo local `infra/terraform.tfvars`.

### Preview local da interface (opcional)

No **host**, antes de provisionar na AWS:

```bash
docker run --rm -d \
  --name cloud-lab-web \
  -p 127.0.0.1:8080:80 \
  --mount type=bind,source="$(pwd)/web",target=/usr/share/nginx/html,readonly \
  nginx:1.28-alpine

# Acesse http://localhost:8080 e encerre ao finalizar:
docker stop cloud-lab-web
```

---

## 2. Provisionamento (Deploy)

No container, em `/workspace/infra`:

```bash
# Inicializar providers (respeitando .terraform.lock.hcl) e validar HCL
terraform init
terraform fmt -check -recursive
terraform validate

# Gerar e revisar o plano antes de aplicar (esperado: 36 to add)
terraform plan -input=false -out=tfplan
terraform show -no-color tfplan

# Aplicar plano aprovado e obter URL da aplicação
terraform apply -input=false tfplan
terraform output -raw application_url
```

> **Regra de ouro:** Nunca modifique arquivos após gerar o `tfplan`. Se o `apply` falhar parcialmente, não rode novamente às cegas - inspecione `terraform state list` e os eventos na AWS.

---

## 3. Homologação da Infraestrutura e Aplicação

### 3.1. Carregar variáveis da sessão

```bash
AWS_REGION="us-east-2"
APP_URL=$(terraform output -raw application_url)
CLUSTER_NAME=$(terraform output -raw cluster_name)
SERVICE_NAME=$(terraform output -raw service_name)
ALB_ARN=$(terraform output -raw alb_arn)
LISTENER_ARN=$(terraform output -raw listener_arn)
TARGET_GROUP_ARN=$(terraform output -raw target_group_arn)
BUCKET_NAME=$(terraform output -raw bucket_name)
WEB_PREFIX=$(terraform output -raw web_object_prefix)
LOG_GROUP_NAME=$(terraform output -raw log_group_name)
```

### 3.2. Validar ECS Service, Tasks e Logs

```bash
# Status do serviço (esperado: ACTIVE, Desired=1, Running=1, Rollout=COMPLETED)
aws ecs describe-services \
  --cluster "$CLUSTER_NAME" --services "$SERVICE_NAME" --region "$AWS_REGION" \
  --query 'services[].{Status:status,Desired:desiredCount,Running:runningCount,Rollout:deployments[0].rolloutState}' \
  --output table

# Status dos containers (esperado: web-init=STOPPED/ExitCode 0 | nginx=RUNNING)
TASK_ARN=$(aws ecs list-tasks --cluster "$CLUSTER_NAME" --service-name "$SERVICE_NAME" \
  --desired-status RUNNING --region "$AWS_REGION" --query 'taskArns[0]' --output text)

aws ecs describe-tasks --cluster "$CLUSTER_NAME" --tasks "$TASK_ARN" --region "$AWS_REGION" \
  --query 'tasks[].containers[].{Name:name,Status:lastStatus,ExitCode:exitCode}' \
  --output table

# Logs do Init Container e Nginx
TASK_ID="${TASK_ARN##*/}"
aws logs get-log-events --log-group-name "$LOG_GROUP_NAME" \
  --log-stream-name "web-init/web-init/$TASK_ID" --region "$AWS_REGION" \
  --start-from-head --query 'events[].message' --output text

aws logs get-log-events --log-group-name "$LOG_GROUP_NAME" \
  --log-stream-name "nginx/nginx/$TASK_ID" --region "$AWS_REGION" \
  --limit 10 --query 'events[].message' --output text
```

### 3.3. Validar ALB, S3, Security Groups e IAM

```bash
# ALB & Target Group (esperado: active / healthy)
aws elbv2 describe-load-balancers --load-balancer-arns "$ALB_ARN" --region "$AWS_REGION" \
  --query 'LoadBalancers[].{State:State.Code,Scheme:Scheme,AZs:AvailabilityZones[].ZoneName}' --output json

aws elbv2 describe-target-health --target-group-arn "$TARGET_GROUP_ARN" --region "$AWS_REGION" \
  --query 'TargetHealthDescriptions[].{State:TargetHealth.State,Port:Target.Port}' --output table

# S3: Objetos, Block Public Access (4x true) e Criptografia (AES256)
aws s3api list-objects-v2 --bucket "$BUCKET_NAME" --region "$AWS_REGION" \
  --query 'Contents[].{Key:Key,Bytes:Size}' --output table
aws s3api get-public-access-block --bucket "$BUCKET_NAME" --region "$AWS_REGION"
aws s3api get-bucket-encryption --bucket "$BUCKET_NAME" --region "$AWS_REGION"

# Security Groups (ALB recebe 0.0.0.0/0:80; ECS recebe apenas do SG do ALB)
ALB_SG_ID=$(terraform output -raw alb_security_group_id)
ECS_SG_ID=$(terraform output -raw ecs_security_group_id)
aws ec2 describe-security-group-rules --filters "Name=group-id,Values=$ALB_SG_ID,$ECS_SG_ID" \
  --region "$AWS_REGION" \
  --query 'SecurityGroupRules[].{Group:GroupId,Egress:IsEgress,Port:FromPort,CIDR:CidrIpv4,RefSG:ReferencedGroupInfo.GroupId}' \
  --output table

# IAM: Execution Role (2 policies) e Task Role (apenas leitura em web/*)
EXECUTION_ROLE_NAME=$(terraform output -raw execution_role_name)
TASK_ROLE_ARN=$(terraform output -raw task_role_arn)
aws iam list-attached-role-policies --role-name "$EXECUTION_ROLE_NAME" --output table
aws iam list-attached-role-policies --role-name "${TASK_ROLE_ARN##*/}" --output table
```

### 3.4. Teste E2E de Integridade SHA-256 (Local vs. ALB)

Valida que os arquivos servidos pelo ALB possuem exatamente o mesmo hash dos arquivos locais:

```bash
(
  set -euo pipefail

  for FILE in \
    index.html \
    css/styles.css \
    js/main.js \
    assets/favicon.svg
  do
    LOCAL_HASH=$(sha256sum "../web/$FILE" | awk '{print $1}')

    REMOTE_HASH=$(curl -fsS "${APP_URL}/${FILE}" \
      | sha256sum \
      | awk '{print $1}')

    if [ "$LOCAL_HASH" = "$REMOTE_HASH" ]; then
      echo "OK - $FILE"
    else
      echo "FALHA - $FILE"
      exit 1
    fi
  done
)
```

---

## 4. Atualização Automatizada (Rolling Deployment)

Qualquer alteração em `web/` recalcula o `web_content_hash` e dispara uma nova revisão da _Task Definition_ sem recriar rede ou ALB.

```bash
# 1. Registrar baseline antes de editar web/
BASELINE_HASH=$(terraform output -raw web_content_hash)
BASELINE_TD=$(terraform output -raw task_definition_arn)
BASELINE_ALB=$(terraform output -raw alb_arn)

# 2. Após alterar arquivos em web/, planejar e aplicar
# Esperado: Plan: 1 to add, 2 to change, 1 to destroy (33 recursos preservados)
terraform plan -input=false -out=tfplan
terraform show -no-color tfplan
terraform apply -input=false tfplan

# 3. Confirmar nova revisão e preservação do endpoint
printf 'Task Def : %s -> %s\n' "${BASELINE_TD##*/}" "$(terraform output -raw task_definition_arn | awk -F/ '{print $NF}')"
printf 'Web Hash : %s -> %s\n' "$BASELINE_HASH" "$(terraform output -raw web_content_hash)"
test "$BASELINE_ALB" = "$(terraform output -raw alb_arn)" && echo "OK - ALB preservado"
```

> **Limitações conhecidas:** Objetos S3 usam chaves fixas (rollback de Task Definition não reverte arquivos estáticos) e alterações isoladas em `config/vars.env` não disparam redeploy automático via hash.

---

## 5. Verificação de Convergência & Troubleshooting

### Convergência (Idempotência)

```bash
# Deve retornar: "No changes. Your infrastructure matches the configuration."
terraform plan -input=false
```

### Diagnóstico rápido

| Sintoma                        | Onde investigar                                                                 |
| :----------------------------- | :------------------------------------------------------------------------------ |
| `AccessDenied` no apply        | Identidade IAM, região configurada e restrições do AWS Free Plan.               |
| `ResourceInitializationError`  | _Execution Role_ sem acesso ao `config/vars.env` no S3 ou falha de rede.        |
| `web-init` com `ExitCode != 0` | Logs do stream `web-init` e permissão `s3:GetObject` da _Task Role_ em `web/*`. |
| Target Group `unhealthy`       | `web-init` falhou (Nginx não subiu) ou divergência de porta/SG entre ALB e ECS. |
| Bucket não destrói no teardown | Objetos órfãos fora do controle do Terraform no bucket S3.                      |

Para inspecionar os últimos eventos do serviço ECS:

```bash
aws ecs describe-services --cluster "$CLUSTER_NAME" --services "$SERVICE_NAME" \
  --region "$AWS_REGION" --query 'services[].events[0:5].message' --output json
```

---

## 6. Teardown e Encerramento

### 6.1. Destruir infraestrutura AWS

```bash
# Conferir conta e recursos antes de destruir
aws sts get-caller-identity --region "$AWS_REGION"
terraform state list

# Planejar e executar destruição (esperado: 36 destroyed)
terraform plan -destroy -input=false -out=destroy.tfplan
terraform show -no-color destroy.tfplan
terraform apply -input=false destroy.tfplan

# Validar state vazio e limpar planos temporários (NUNCA apague o tfstate)
terraform state list
rm -f tfplan destroy.tfplan
```

> **Checklist final:** Confirme no console AWS que não restaram ALB, cluster/tasks ECS, bucket S3, VPC, Security Groups, roles IAM, Log Groups ou IPs públicos faturáveis.

### 6.2. Encerrar container e conferir Git

```bash
# Sair do container e pará-lo no host
exit
docker stop terraform-cloud-lab

# Garantir que state, .tfvars, vars.env e planos não estejam rastreados
git status --short --branch
```

---

[Voltar ao README](./README.md)
