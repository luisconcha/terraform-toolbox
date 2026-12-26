# BCB Data Lab - Runbook Operacional

Execução local, implantação AWS (HTTPS), operação e limpeza. Executar as etapas na ordem apresentada; interromper em caso de falha.

## 1. Pré-requisitos

WSL2/Ubuntu, Git, Docker Engine, Compose V2, Bash, cURL e navegador. Terraform, AWS CLI e Python são fornecidos por containers.

```bash
# WSL2 - raiz do repositório
git --version
docker version
docker compose version
bash --version
curl --version
cd bcb_data_lab
git status
```

Para AWS: conta e identidade IAM autorizadas, região `us-east-2`, domínio gerenciado no Cloudflare e orçamento disponível. Não são necessários para execução local.

Não versionar credenciais, configurações sensíveis, states ou planos. Revisar e autorizar cada apply/destroy; preservar dados e backend até autorização específica. Manter variáveis na mesma sessão Bash ou redefini-las ao retomá-la.

## 2. Execução local

**WSL2 - raiz do laboratório.**

```bash
cp -n config/.env.example config/.env
chmod 600 config/.env
id -u
id -g
```

Editar `config/.env`: prefixo, UID/GID, portas e senhas distintas em `POSTGRES_PASSWORD` e `POSTGRES_SERVICE_PASSWORD`. Manter `RAW_STORAGE_TYPE=local`.

```bash
docker compose --env-file config/.env config --quiet
docker compose --env-file config/.env build
bash database/scripts/setup.sh
docker compose --env-file config/.env up -d --wait
docker compose --env-file config/.env ps
```

Esperado: migrations até V004 e db/api/web saudáveis. Não alterar migrations aplicadas.

```bash
# Carga histórica inicial ou ampliação
docker compose --env-file config/.env run --rm etl python etl.py --mode historical
# Atualização incremental
docker compose --env-file config/.env run --rm etl
```

Referências no `.env`: `ETL_HISTORY_YEARS=2`, `ETL_OVERLAP_DAYS=7`, `ETL_OVERLAP_MONTHS=3`. Esperado: exit 0, RAW na Bronze, Silver processada e Gold disponível.

```bash
BASE_URL=http://127.0.0.1:8080
curl -fsS "$BASE_URL/" -o /dev/null
curl -fsS "$BASE_URL/api/health"
curl -fsS "$BASE_URL/api/ready"
curl -fsS "$BASE_URL/api/indicators/latest"
```

Validar dashboard, gráficos e datas no navegador; ajustar porta conforme `WEB_HOST_PORT`.

```bash
# Diagnóstico
docker compose --env-file config/.env logs --tail=100 db api web
docker stats --no-stream
# Interromper
docker compose --env-file config/.env stop
# Retomar
docker compose --env-file config/.env up -d --wait
```

Porta 5432 ocupada: verificar Windows e WSL2, ajustar `POSTGRES_HOST_PORT`. Senha: testar TCP de outro container (trust local não comprova senha); editar `.env` não redefine senha existente. HTTP 502: verificar API e DNS interno do Nginx. SGS HTML/200: consultar logs do ETL. Dados antigos: verificar última carga e datas. Não usar `down -v` rotineiramente.

## 3. Terraform Toolbox e autenticação AWS

**WSL2 - raiz do laboratório.** Ajustar prefixo e manter consistente em todo o ambiente.

```bash
PROJECT_PREFIX=lacc
PROJECT_NAME=bcb-data-lab
IMAGE_PREFIX="${PROJECT_PREFIX}-${PROJECT_NAME}"
TOOLBOX_IMAGE="${IMAGE_PREFIX}-toolbox:1.0.0"
AWS_PROFILE=default
AWS_REGION=us-east-2

docker build --target toolbox --build-arg USER_UID="$(id -u)" \
    --build-arg USER_GID="$(id -g)" -t "$TOOLBOX_IMAGE" .
```

Somente se não houver perfil configurado:

```bash
mkdir -p "$HOME/.aws"
chmod 700 "$HOME/.aws"
docker run --rm -it \
    --mount type=bind,source="$HOME/.aws",target=/home/developer/.aws \
    "$TOOLBOX_IMAGE" aws configure --profile "$AWS_PROFILE"
```

Informar chaves da identidade IAM (nunca root), região `us-east-2` e formato `json`.

```bash
docker run --rm -it \
    --mount type=bind,source="$(pwd)",target=/workspace \
    --mount type=bind,source="$HOME/.aws",target=/home/developer/.aws,readonly \
    -e AWS_PROFILE="$AWS_PROFILE" -e AWS_REGION="$AWS_REGION" \
    -e AWS_DEFAULT_REGION="$AWS_REGION" "$TOOLBOX_IMAGE"
```

**Toolbox:**

```bash
pwd; whoami
terraform version
aws --version
aws configure list
aws sts get-caller-identity
```

Esperado: `/workspace`, `developer`, conta e região corretas. Em falhas, conferir perfil, token, IAM e UID/GID. Não incorporar credenciais nem montar socket Docker. `exit` encerra o container sem apagar arquivos compartilhados.

## 4. Bootstrap do backend remoto

**Toolbox - `/workspace`.** Bucket exclusivo de states, independente da Bronze.

```bash
PROJECT_PREFIX=lacc
PROJECT_NAME=bcb-data-lab
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
TFSTATE_BUCKET="${PROJECT_PREFIX}-${PROJECT_NAME}-tfstate-${AWS_ACCOUNT_ID}-${AWS_REGION}"
echo "$TFSTATE_BUCKET"
aws s3api head-bucket --bucket "$TFSTATE_BUCKET" --expected-bucket-owner "$AWS_ACCOUNT_ID"
```

Confirmar identidade e região. Se existir, preservar e validar. Erro 403: investigar, não presumir inexistência. Criar somente se comprovadamente inexistente:

```bash
aws s3api create-bucket --bucket "$TFSTATE_BUCKET" --region "$AWS_REGION" \
    --create-bucket-configuration LocationConstraint="$AWS_REGION" \
    --object-ownership BucketOwnerEnforced
aws s3api put-public-access-block --bucket "$TFSTATE_BUCKET" \
    --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
aws s3api put-bucket-encryption --bucket "$TFSTATE_BUCKET" \
    --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
aws s3api put-bucket-versioning --bucket "$TFSTATE_BUCKET" --versioning-configuration Status=Enabled
```

```bash
aws s3api get-bucket-location --bucket "$TFSTATE_BUCKET"
aws s3api get-bucket-ownership-controls --bucket "$TFSTATE_BUCKET"
aws s3api get-public-access-block --bucket "$TFSTATE_BUCKET"
aws s3api get-bucket-encryption --bucket "$TFSTATE_BUCKET"
aws s3api get-bucket-versioning --bucket "$TFSTATE_BUCKET"
```

Esperado: Ohio, BucketOwnerEnforced, quatro bloqueios públicos ativos, AES256 e Enabled. Aguardar 15 minutos após habilitar versionamento pela primeira vez antes de gravar state.

```bash
for module in registry platform; do
    backend="infra/${module}/backend.hcl"
    if [ ! -f "$backend" ]; then
        sed -e "s/^bucket[[:space:]]*=.*/bucket = \"${TFSTATE_BUCKET}\"/" \
            -e "s/^region[[:space:]]*=.*/region = \"${AWS_REGION}\"/" \
            "${backend}.example" > "$backend" || break
    fi
    cat "$backend"
done
```

Conferir bucket, região, `encrypt=true`, `use_lockfile=true` e keys independentes:

- `bcb-data-lab/https/registry/terraform.tfstate`
- `bcb-data-lab/https/platform/terraform.tfstate`

HTTP usa as mesmas estruturas sob `bcb-data-lab/http/`. Não misturar states. Restringir IAM, não versionar backend.hcl nem remover states/locks manualmente. Mudanças de bucket/key exigem avaliação de migração antes de init.

## 5. Pre-flight do provisionamento

**Toolbox - `/workspace`:** confirmar conta, região e backend antes de cada ciclo.

```bash
aws sts get-caller-identity
echo "$AWS_REGION"
for module in registry platform; do
    cp -n "infra/$module/terraform.tfvars.example" "infra/$module/terraform.tfvars" || break
done
```

Revisar `prefix`, `project_name`, `environment` e `aws_region` em ambos os módulos. Não versionar tfvars. Em um novo provisionamento após destroy, recriar os dois CNAMEs nas etapas 7 e 8, usando os outputs atuais do Terraform.

**WSL2:** para acesso restrito, obter IPv4 público atual.

```bash
PUBLIC_IP=$(curl -4fsS https://checkip.amazonaws.com) && echo "${PUBLIC_IP}/32"
```

**Platform - terraform.tfvars:** substituir domínio e configurar o modo de acesso ao ALB; conferir tags.

- Acesso restrito: IPv4 público atual com máscara `/32`.
- Acesso público: `0.0.0.0/0`, após revisão dos controles de segurança, WAF e potenciais custos adicionais.

```hcl
domain_name         = "bcb-data-lab.example.com"
allowed_ipv4_cidr   = "203.0.113.10/32"
web_desired_count   = 0
schedule_enabled    = false
backend_image_tag   = "1.0.0-aws"
web_image_tag       = "1.0.0-aws"
migration_image_tag = "1.0.0-aws"
```

Utilizar `0.0.0.0/0` somente quando o acesso público ao ALB for intencional e autorizado. Preservar o isolamento dos workloads e do banco de dados.

Web só após Migration/ETL; Scheduler só após homologação Web.

### Procedimento Terraform reutilizável

**Toolbox - root module indicado em cada etapa.** Na primeira inicialização ou após mudanças pertinentes:

```bash
terraform init -backend-config=backend.hcl
terraform fmt -recursive
terraform fmt -recursive -check
terraform validate
```

Se mudar backend, avaliar migração antes de usar `init -reconfigure`. Para cada alteração normal:

```bash
terraform plan -out=tfplan
terraform show -no-color tfplan > tfplan.txt
```

Revisar o plano integral, confirmar resultado esperado e obter autorização. Somente então:

```bash
terraform apply tfplan
```

Não aplicar plano vazio, antigo ou de outro módulo. Se configuração/state mudar, gerar e revisar novo plano. Não publicar planos ou relatórios.

## 6. Provisionamento do Registry e imagens ECR

**Toolbox:** `cd /workspace/infra/registry`. Executar inicialização e ciclo Terraform da seção 5. Esperado inicialmente: 6 add, 0 change, 0 destroy.

```bash
terraform state list
terraform output repository_names
terraform output repository_urls
```

Três repositórios e três políticas de retenção: tags imutáveis, AES256, scan on push, cinco imagens recentes.

**WSL2 - raiz do laboratório:** reutilizar variáveis da seção 3 (redefinir se necessário).

```bash
IMAGE_TAG=1.0.0-aws
docker build --platform linux/amd64 --target backend -t "${IMAGE_PREFIX}-backend:${IMAGE_TAG}" .
docker build --platform linux/amd64 --target web --build-arg NGINX_CONFIG=nginx.aws.conf \
    -t "${IMAGE_PREFIX}-web:${IMAGE_TAG}" .
docker build --platform linux/amd64 --target migration -t "${IMAGE_PREFIX}-migration:${IMAGE_TAG}" .
docker image ls --filter "reference=${IMAGE_PREFIX}-*:${IMAGE_TAG}"
```

Imagens locais homologadas da versão desejada podem ser reutilizadas. Autenticar via AWS CLI da Toolbox:

```bash
aws_cli() {
    docker run --rm \
        --mount type=bind,source="$HOME/.aws",target=/home/developer/.aws,readonly \
        -e AWS_PROFILE="$AWS_PROFILE" -e AWS_REGION="$AWS_REGION" \
        -e AWS_DEFAULT_REGION="$AWS_REGION" "$TOOLBOX_IMAGE" aws "$@"
}
AWS_ACCOUNT_ID=$(aws_cli sts get-caller-identity --query Account --output text)
ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
echo "$ECR_REGISTRY"
```

Confirmar conta e região; comparar nomes com outputs Registry.

```bash
aws_cli ecr get-login-password --region "$AWS_REGION" | docker login --username AWS --password-stdin "$ECR_REGISTRY"
```

Após `Login Succeeded`:

```bash
for component in backend web migration; do
    LOCAL_IMAGE="${IMAGE_PREFIX}-${component}:${IMAGE_TAG}"
    REMOTE_IMAGE="${ECR_REGISTRY}/${LOCAL_IMAGE}"
    docker tag "$LOCAL_IMAGE" "$REMOTE_IMAGE" && docker push "$REMOTE_IMAGE" || break
done
```

Se houver falha, investigar antes de continuar. Validar as três tags e digests:

```bash
for component in backend web migration; do
    aws_cli ecr describe-images --repository-name "${IMAGE_PREFIX}-${component}" \
        --image-ids imageTag="$IMAGE_TAG" \
        --query 'imageDetails[].{Tags:imageTags,Digest:imageDigest}' --output json || break
done
docker logout "$ECR_REGISTRY"
```

Não sobrescrever tags imutáveis: reutilizar imagem confirmada ou publicar nova tag e atualizar tfvars. Falhas: conferir IAM, login, nomes e arquitetura amd64. Prosseguir somente com as três imagens disponíveis.

## 7. Certificado ACM e validação DNS

**Toolbox:** `cd /workspace/infra/platform`; inicializar conforme seção 5. Target excepcional, somente para o certificado:

```bash
terraform plan -target=module.acm.aws_acm_certificate.main -out=tfplan-acm
terraform show -no-color tfplan-acm > tfplan-acm.txt
```

Após revisão e autorização:

```bash
terraform apply tfplan-acm
terraform output -json domain_validation_options
```

**Cloudflare - DNS -> Records:** CNAME 1 de validação ACM: Type=`resource_record_type`, Name=`resource_record_name`, Target=`resource_record_value`, DNS only, TTL Auto. Criar novamente o registro após destroy, utilizando os valores atuais do certificado. Evitar duplicação do sufixo da zona.

**PowerShell:** substituir os placeholders pelo nome do registro e servidor DNS autoritativo da zona.

```powershell
nslookup -type=CNAME NOME_DO_REGISTRO SERVIDOR_DNS_AUTORITATIVO
```

**Toolbox:**

```bash
CERTIFICATE_ARN=$(terraform output -raw certificate_arn)
aws acm describe-certificate --certificate-arn "$CERTIFICATE_ARN" \
    --query 'Certificate.{Domain:DomainName,Status:Status}' --output json
```

Aguardar `ISSUED`; se pendente, conferir DNS. Preservar CNAME de validação enquanto certificado ativo.

## 8. Provisionamento da Platform

**Toolbox - `/workspace/infra/platform`.** Confirmar pre-flight, imagens e ACM ISSUED. Executar ciclo Terraform da seção 5. Referência: 79 add, 0 change, 0 destroy (ACM existente).

```bash
terraform state list | grep -vE '(^|\.)data\.' | wc -l
terraform output
terraform output -raw alb_dns_name
```

Esperado: 80 recursos gerenciados, Web 0 e Scheduler desativado.

**Cloudflare:** CNAME 2 de acesso: Name=subdomínio de `domain_name`, Target=`alb_dns_name`, DNS only, TTL Auto. Criar novamente o registro após destroy ou atualizar o destino a cada novo ALB; não alterar outros registros ou SSL global.

**PowerShell:** `nslookup -type=CNAME DOMINIO SERVIDOR_DNS_AUTORITATIVO` (substituir valores). Esperado: destino ALB.

**Toolbox:**

```bash
DB_INSTANCE_ID=$(terraform output -raw db_instance_id)
aws rds describe-db-instances --db-instance-identifier "$DB_INSTANCE_ID" \
    --query 'DBInstances[].DBInstanceStatus' --output text
terraform output schedule_state
terraform plan
```

Esperado: RDS available, Scheduler DISABLED, No changes. IAM: investigar permissões e eventual restrição organizacional sem presumir SCP. RDS: investigar diferenças de apply_method/pending-reboot antes de alterar parâmetros.

## 9. Configuração dos segredos

**Toolbox - Platform:**

```bash
ETL_SECRET_ARN=$(terraform output -raw etl_secret_arn)
API_SECRET_ARN=$(terraform output -raw api_secret_arn)
echo "$ETL_SECRET_ARN"; echo "$API_SECRET_ARN"
```

**Console AWS - Secrets Manager:** localizar ARNs e gravar JSON com senhas fortes e distintas (substituir placeholders):

```json
{ "username": "bcb_etl", "password": "<senha-etl>" }
```

```json
{ "username": "bcb_api", "password": "<senha-api>" }
```

Master `db_admin` gerenciado pelo RDS. Não registrar valores em logs ou arquivos.

```bash
for ARN in "$ETL_SECRET_ARN" "$API_SECRET_ARN"; do
    aws secretsmanager list-secret-version-ids --secret-id "$ARN" \
        --query '{Secret:Name,Stages:Versions[].VersionStages}' --output json || break
done
```

Esperado: AWSCURRENT nos dois; isso não comprova senha válida. Em desenvolvimento, usar sufixo local `-01`, reutilizá-lo e incrementar apenas em conflito; exemplo definitivo vazio. Se houver conflito no provisionamento, revisar `secret_name_suffix` e novo plano autorizado.

## 10. Preparação do banco de dados - Migration

**Toolbox - Platform:**

```bash
terraform output ecs_cluster_name
terraform output migration_task_definition_arn
terraform output vpc_id
terraform output private_subnet_ids
terraform output migration_security_group_id
```

**Console AWS - ECS -> Clusters -> Tasks -> Run new task:** cluster e VPC dos outputs, FARGATE, LATEST, família/revisão atual da Migration, uma task, ambas as subnets privadas, SG Migration, Public IP Disabled, sem overrides. Aguardar encerramento.

### Validação reutilizável de tasks

**Toolbox - Platform:** usar ID completo e container correto (`migration` ou `etl`).

```bash
ECS_CLUSTER=$(terraform output -raw ecs_cluster_name)
LOG_GROUP=$(terraform output -raw log_group_name)
TASK_ID="<ID-completo-da-task>"
COMPONENT=migration
aws ecs describe-tasks --cluster "$ECS_CLUSTER" --tasks "$TASK_ID" \
    --query 'tasks[].{Status:lastStatus,StopCode:stopCode,Reason:stoppedReason,Containers:containers[].{Name:name,ExitCode:exitCode}}' --output json
aws logs get-log-events --log-group-name "$LOG_GROUP" \
    --log-stream-name "${COMPONENT}/${COMPONENT}/${TASK_ID}" --start-from-head \
    --query 'events[].message' --output json --no-cli-pager
```

Esperado: STOPPED, EssentialContainerExited, ExitCode 0; identidades e permissões configuradas, migrations V001–V004 validadas, preparação concluída. Mensagem informativa Flyway não é falha isolada. ID truncado pode causar InvalidParameterException. Não avançar se falhar.

## 11. Carga histórica - ETL

**Toolbox - Platform:**

```bash
terraform output etl_task_definition_arn
terraform output etl_security_group_id
terraform output bronze_bucket_name
```

**Console ECS:** repetir configurações de rede e execução da seção 10, usando família/revisão ETL e SG ETL. Container overrides (`etl`):

- Command: `python,etl.py,--mode,historical`
- Environment: `ETL_HISTORY_YEARS=10`

Executar uma task. Overrides não alteram o padrão incremental nem o histórico padrão de dois anos. Repetir validação da seção 10 com `COMPONENT=etl` e novo TASK_ID.

Esperado: exit 0, zero falhas, Silver processada e três JSON da execução em S3 `data/raw/sgs/`. Referência HTTPS: 6.282 registros (2.509 dólar, 3.653 Selic, 120 IPCA); não é quantidade fixa. HTML/200 do SGS não é extração válida. Não ativar Web antes do sucesso.

## 12. Ativação da aplicação Web/API

**Toolbox - Platform:** alterar tfvars para `web_desired_count=1`, mantendo `schedule_enabled=false`. Ciclo da seção 5; esperado 0 add, 1 change, 0 destroy.

```bash
ECS_CLUSTER=$(terraform output -raw ecs_cluster_name)
WEB_SERVICE=$(terraform output -raw web_service_name)
TARGET_GROUP_ARN=$(terraform output -raw target_group_arn)
aws ecs describe-services --cluster "$ECS_CLUSTER" --services "$WEB_SERVICE" \
    --query 'services[].{Status:status,Desired:desiredCount,Running:runningCount,Pending:pendingCount}' --output json
aws elbv2 describe-target-health --target-group-arn "$TARGET_GROUP_ARN" --output json
```

Esperado: ACTIVE, Desired/Running 1, Pending 0, target healthy. Falhas: eventos ECS, logs, credenciais e health checks.

## 13. Homologação HTTPS e segurança

**WSL2:** substituir domínio pelo configurado.

```bash
DOMAIN=bcb-data-lab.example.com
curl -I "http://${DOMAIN}"
curl -I "https://${DOMAIN}"
curl -fsS "https://${DOMAIN}/api/health"
curl -fsS "https://${DOMAIN}/api/ready"
```

Esperado: HTTP 301 para HTTPS, HTTPS 200, health/ready OK. Sem `-k`. No navegador, conferir certificado, dashboard, indicadores, gráficos e datas.

**Toolbox - Platform:**

```bash
ALB_ARN=$(terraform output -raw alb_arn)
aws elbv2 describe-listeners --load-balancer-arn "$ALB_ARN"
aws wafv2 get-web-acl-for-resource --resource-arn "$ALB_ARN" \
    --query 'WebACL.{Name:Name,Rules:Rules[].Name}' --output json
```

Esperado: listener 80 redirect, 443 forward, Web ACL regional associada, `rate-limit` (500/300s por IP, aproximado) e `aws-common-rules` (AWSManagedRulesCommonRuleSet). Conferir parâmetros das regras no Console WAF. TLS termina no ALB, HTTP interno, RDS TLS verify-full. Não simular ataques nem confundir homologação com auditoria.

## 14. Ativação do Scheduler

**Toolbox - Platform:** após homologação Web, ajustar tfvars:

```hcl
schedule_enabled    = true
schedule_expression = "cron(0 6 * * ? *)"
schedule_timezone   = "America/Sao_Paulo"
```

Ciclo da seção 5; esperado 0 add, 1 change, 0 destroy.

```bash
SCHEDULE_NAME=$(terraform output -raw schedule_name)
SCHEDULE_GROUP=$(terraform output -raw schedule_group_name)
aws scheduler get-schedule --name "$SCHEDULE_NAME" --group-name "$SCHEDULE_GROUP" \
    --query '{Name:Name,State:State,Expression:ScheduleExpression,Timezone:ScheduleExpressionTimezone}' --output json
```

Esperado: ENABLED, diariamente 06h Brasília, ETL incremental. Fargate 1.4.0, janela flexível OFF, dois retries, idade máxima 3600s; retry de invocação não é retry do ETL.

Aguardar execução natural, sem alterar cron. Validar task/logs (seção 10), Bronze/Silver (seção 11) e atualização dos indicadores. Zero registros afetados pode ser válido. Só declarar homologação automática após execução bem-sucedida.

## 15. Operação, monitoramento e convergência

**Toolbox - Platform:**

```bash
ECS_CLUSTER=$(terraform output -raw ecs_cluster_name)
LOG_GROUP=$(terraform output -raw log_group_name)
BRONZE_BUCKET=$(terraform output -raw bronze_bucket_name)
aws ecs list-tasks --cluster "$ECS_CLUSTER"
aws logs tail "$LOG_GROUP" --since 24h
aws s3 ls "s3://${BRONZE_BUCKET}/data/raw/sgs/" --recursive
```

CloudWatch: selecionar stream da task, ampliar janela temporal, considerar UTC nos logs/partições. Metadados ECS encerrados podem desaparecer; logs retidos sete dias. HTTP 200 não comprova atualidade: conferir datas e última carga bem-sucedida.

**Billing:** acompanhar diariamente custos, créditos e prazo autorizado; considerar atraso e outros recursos da conta. Orçamento não é limite rígido. Verificar ECS, RDS, NAT, ALB, WAF, S3, ECR e CloudWatch.

**Toolbox:** em cada root module (`/workspace/infra/registry` e `/workspace/infra/platform`):

```bash
terraform state list | grep -vE '(^|\.)data\.' | wc -l
terraform state list | grep -E '(^|\.)data\.'
terraform plan
```

Referência HTTPS: Registry 6, Platform 80 + 5 data sources. Esperado No changes; investigar drift antes de corrigir. Ausência de data sources no Registry é normal. Não aplicar plano vazio.

Laboratório: um NAT, RDS Single-AZ, hardening de imagens/aplicação pendente; sem alegação de HA, teste de carga ou prontidão para produção.

## 16. Destroy e limpeza do ambiente

**Somente com autorização explícita. Ordem: Platform -> Registry.** Preservar backend remoto.

### Interromper workloads e preparar dados

**Toolbox - `/workspace/infra/platform`:** confirmar diretório, identidade, região, configuração do backend remoto e workspace esperado. Conferir a chave Platform e a inicialização do backend conforme seção 5; o conteúdo de `backend.hcl` isoladamente não comprova o backend ativo.

```bash
pwd
aws sts get-caller-identity
echo "$AWS_REGION"
cat backend.hcl
terraform workspace show
grep -nE '^[[:space:]]*(web_desired_count|schedule_enabled)[[:space:]]*=' terraform.tfvars
terraform console
```

No console Terraform, consultar separadamente `var.web_desired_count` e `var.schedule_enabled`; sair com `exit`. Usar os mesmos parâmetros e contexto do plan. Se os valores efetivos não forem `0` e `false`, ajustar tfvars e verificar novamente. Executar ciclo da seção 5 com autorização se houver mudanças; não aplicar plano vazio. Validar seções 12 e 14: Desired/Running/Pending 0, Scheduler DISABLED. Não iniciar novas tasks.

```bash
ECS_CLUSTER=$(terraform output -raw ecs_cluster_name)
aws ecs list-tasks --cluster "$ECS_CLUSTER" --desired-status RUNNING
aws ecs list-tasks --cluster "$ECS_CLUSTER" --desired-status STOPPED
BRONZE_BUCKET=$(terraform output -raw bronze_bucket_name)
echo "$BRONZE_BUCKET"
```

Confirmar nenhuma task ativa ou em encerramento; tasks históricas STOPPED podem aparecer (consultar lastStatus via describe-tasks). Decidir retenção de PostgreSQL, RAW, logs, snapshots e evidências antes de destruir. RDS sem snapshot final: preservar dados necessários previamente.

**Console S3:** após autorização de descarte, selecionar somente bucket Bronze, usar Empty (Vazio, no Console em português), remover objetos, versões e delete markers. Não excluir bucket nem tocar no backend.

```bash
aws s3api list-object-versions --bucket "$BRONZE_BUCKET"
aws s3api list-objects-v2 --bucket "$BRONZE_BUCKET"
aws s3api list-multipart-uploads --bucket "$BRONZE_BUCKET"
```

Esperado: sem versões, delete markers, objetos atuais ou uploads multipart pendentes. Campos de listas podem estar ausentes quando vazios. Se houver resíduos, investigar e tratar somente após autorização; não prosseguir enquanto o Bronze não estiver vazio.

### Destruir Platform e Registry

**Toolbox - Platform:**

```bash
terraform plan -destroy -out=tfplan
terraform show -no-color tfplan > tfplan.txt
```

Referência: 80 destroy, sem add/change. Revisar integralmente, excluir possibilidade de recursos compartilhados e obter autorização explícita antes de `terraform apply tfplan`. Confirmar `terraform state list` sem recursos gerenciados.

**Toolbox - Registry:**

```bash
cd /workspace/infra/registry
cat backend.hcl
terraform workspace show
terraform output repository_names
```

Confirmar backend Registry, com chave distinta da Platform, e os três nomes retornados antes de excluir imagens.

**Console ECR:** após autorização de descarte, abrir os três repositórios do laboratório e excluir todas as imagens. Não excluir os repositórios. Preservar imagens Docker locais.

**Toolbox - Registry:** validar cada repositório com os nomes retornados pelo output e a região configurada (exemplo abaixo para o laboratório de referência).

```bash
for repo in lacc-bcb-data-lab-{backend,migration,web}; do
    echo "=== $repo ==="
    aws ecr list-images --repository-name "$repo" --region us-east-2 --output json
done
```

Esperado: `imageIds: []` nos três repositórios, sem erros de consulta. Adaptar nomes e região ao ambiente efetivo.

**Toolbox - Registry:** repetir plan -destroy e revisão acima (referência 6 destroy). Após autorização específica, aplicar plano salvo e confirmar state vazio. Se repositórios já tiverem sido removidos manualmente, revisar plano atualizado com refresh e reconciliar mediante apply autorizado; não usar state rm para simular limpeza.

### Limpeza final

**Cloudflare:** após autorização, remover os dois CNAMEs exclusivos do laboratório: acesso ao ALB destruído e validação ACM do certificado excluído. Confirmar ausência de ambos. Recriar nas seções 7 e 8 em novo provisionamento. Não alterar DNS de terceiros ou SSL global.

**Console AWS:** auditar os recursos exclusivos do laboratório na região configurada (IAM é global). Preservar recursos padrão, compartilhados e de outros projetos.

| Serviço         | Verificação pós-destroy                                                                                                                 |
| --------------- | --------------------------------------------------------------------------------------------------------------------------------------- |
| EC2/VPC/ELB     | ALB, NAT, EIP, ENI, VPC, sub-redes e grupos de segurança exclusivos ausentes. NAT em `Deleted` pode permanecer temporariamente visível. |
| ECS             | Cluster, serviços, tasks e definições ativas ausentes. Conferir revisões `INACTIVE` das famílias Web, Migration e ETL.                  |
| Scheduler       | Agendamento e grupo exclusivos ausentes; preservar `default`.                                                                           |
| RDS             | Instâncias, snapshots e backups automatizados (região atual, replicados e retidos) ausentes conforme decisão de retenção.               |
| S3              | Bronze ausente; backend remoto preservado.                                                                                              |
| ECR             | Três repositórios exclusivos ausentes.                                                                                                  |
| CloudWatch      | Grupo de logs e eventuais alarmes exclusivos ausentes. Métricas históricas podem permanecer visíveis.                                   |
| ACM/WAF         | Certificado e Web ACL exclusivos ausentes; conferir região e escopo.                                                                    |
| Secrets Manager | Conferir segredos ativos e programados para exclusão.                                                                                   |
| IAM             | Conferir funções e políticas personalizadas exclusivas; preservar funções vinculadas a serviços e identidades compartilhadas.           |

**ECS:** revisões inativas não geram cobrança de Fargate por sua existência. Após autorização específica, excluir somente revisões históricas exclusivas do laboratório; não alterar outras famílias. A exclusão é assíncrona (`DELETE_IN_PROGRESS`); conferir conclusão posteriormente e registrar pendências.

**Secrets Manager:** segredos em recuperação podem impedir reutilização de nomes; não forçar exclusão indiscriminada. Para incluir segredos programados para exclusão na auditoria, consultar `aws secretsmanager list-secrets --include-planned-deletion` na região correta, sem recuperar valores.

**FinOps:** conferir Cost Explorer após atualização dos dados de faturamento, distinguindo consumo anterior ao destroy, custos residuais e custos intencionais do backend remoto. Registrar pendências e evidências sanitizadas; não presumir custo zero apenas por states vazios.

**Toolbox - `/workspace`:** remover apenas planos e relatórios temporários.

```bash
cd /workspace
for module in registry platform; do
    rm -f "infra/$module/tfplan" "infra/$module/tfplan.txt" \
          "infra/$module/tfplan-acm" "infra/$module/tfplan-acm.txt"
done
git status
```

Preservar backend e versões de states, `.terraform.lock.hcl`, imagens locais, configurações protegidas, código e evidências sanitizadas. Remoção do backend exige operação e autorização independentes.

Encerrar somente após confirmar states sem recursos gerenciados, DNS tratado, dados conforme decisão de retenção e ausência de recursos faturáveis inesperados. Registrar e acompanhar pendências administrativas e de faturamento até sua confirmação; não declarar verificações pendentes como concluídas.
