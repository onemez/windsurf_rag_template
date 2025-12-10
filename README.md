# Azure IaC – OpenAI & Model Capacity Overview

This repo manages Azure infrastructure as code (IaC) for our Azure OpenAI–backed services using **Bicep** and **GitHub Actions**.

---

## 1. What This IaC Deploys

- **Core resources**
  - Azure OpenAI resource(s) and model deployments
  - App/API infrastructure that calls Azure OpenAI
  - Monitoring (Log Analytics workspace, alerts, dashboards)

- **Environments**
  - `dev`, `test`, `prod` (adjust to actual envs)
  - Each environment is driven by its own Bicep parameter file and GitHub Actions workflow inputs

---

## 2. Prerequisites

- **Tools (local use / debugging)**
  - [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli)
  - [Bicep CLI](https://learn.microsoft.com/azure/azure-resource-manager/bicep/install)
  - Access to this repo and our GitHub organization

- **Permissions**
  - Contributor or higher on the target subscription
  - Access to the GitHub environment / secrets used for deployments
  - Access to Azure Key Vault if you need to inspect secrets

---

## 3. Configuration

- **Bicep files**
  - `main.bicep`: entrypoint for the deployment
  - `modules/`: shared Bicep modules (e.g., OpenAI, monitoring, networking)

- **Parameters**
  - Environment-specific parameter files, for example:
    - `parameters/dev.bicepparam`
    - `parameters/test.bicepparam`
    - `parameters/prod.bicepparam`
  - Typical parameters:
    - `location`
    - `resourceGroupName`
    - OpenAI model names and deployment names
    - Per-environment naming suffixes

- **Secrets**
  - Stored as **GitHub Actions secrets** (e.g., `AZURE_CREDENTIALS`, `OPENAI_API_KEY` if needed by apps)
  - Optionally mirrored into **Azure Key Vault** by IaC or app pipelines
  - Never committed to the repo

---

## 4. Deployment Flow (GitHub Actions)

### 4.1 Workflows

- GitHub Actions workflows (examples, adjust to your actual files):
  - `.github/workflows/deploy-dev.yml`
  - `.github/workflows/deploy-test.yml`
  - `.github/workflows/deploy-prod.yml`

Each workflow typically:

1. Logs into Azure using `AZURE_CREDENTIALS` (service principal).
2. Runs `az deployment sub create` or `az deployment group create` with:
   - `--template-file main.bicep`
   - `--parameters @parameters/<env>.bicepparam`
3. Outputs deployment status in the Actions UI.

### 4.2 Local Validation / What-If

For debugging or pre-flight checks, you can run:

```bash
# Login
az login

# Set subscription
az account set --subscription "<SUBSCRIPTION_ID>"

# What-if for dev
az deployment sub what-if \
  --name dev-whatif \
  --location "<region>" \
  --template-file main.bicep \
  --parameters @parameters/dev.bicepparam
```

Use the equivalent `test`/`prod` parameter files for other environments.

---

## 5. Azure OpenAI Capacity & Model Usage

- **Model roles**
  - `gpt-4o`: complex reasoning and user-facing critical flows
  - `gpt-4o-mini` (or similar): high-volume, simple or internal workloads
  - Embeddings model (e.g., `text-embedding-3-small`): search/indexing

- **Quotas**
  - Quotas are per **region + model family** (e.g., `East US` + `gpt-4o`).
  - All deployments of the same family in that region share the same quota.

- **Per-deployment limits**
  - We configure TPM/RPM per deployment (where applicable) so:
    - Prod user flows get most of the capacity.
    - Dev/test/internal/batch workloads cannot starve prod.

See `openai_model_guidance.md` for detailed guidance on sizing quotas, splitting capacity, and monitoring.

---

## 6. Operational Runbook (Basics)

- **If a GitHub Actions deployment fails**
  - Open the failing workflow run in GitHub Actions.
  - Review the `az deployment` error output.
  - Fix Bicep or parameters, push changes, and re-run the workflow.

- **If we see 429s / rate limits from OpenAI**
  - Check:
    - Azure metrics for each OpenAI deployment (TPM/RPM, 429 counts).
    - Which apps or environments are generating most traffic.
  - Potential actions:
    - Rebalance TPM/RPM between deployments.
    - Move lower-priority workloads to `gpt-4o-mini` or another region.
    - Request additional quota or provisioned throughput.

- **Monitoring**
  - Log Analytics / Application Insights:
    - Latency, error rates, and volume for OpenAI calls.
  - Alert rules:
    - High rate of 429/5xx
    - Latency P95/P99 above thresholds

---

## 7. Repo Conventions & Contributions

- **Structure (example)**
  - `main.bicep` – entrypoint
  - `modules/` – shared Bicep modules
  - `parameters/` – environment parameter files
  - `.github/workflows/` – GitHub Actions workflows
  - `openai_model_guidance.md` – model and capacity planning guidance

- **Change process**
  - Update relevant `*.bicepparam` files when adding/modifying resources.
  - Run `az bicep build` or `az deployment what-if` locally if making major changes.
  - Create a PR:
    - Include screenshots or logs from `what-if` for risky changes.
    - Require review before merging (especially for `prod`).
  - For new or changed OpenAI deployments:
    - Confirm required quota is available.
    - Update `openai_model_guidance.md` if capacity assumptions change.
