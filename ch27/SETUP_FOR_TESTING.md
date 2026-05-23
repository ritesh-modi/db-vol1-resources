# Chapter 27 — Manual Setup Required Before Testing

Chapter 27 teaches **production Identity patterns** (service principals,
OAuth M2M, Key Vault scopes, UC Connections, federated CI/CD). Most
listings reference real infrastructure that has to be created by you
before the agent can execute them. This document lists every prerequisite
in priority order.

For each step: do the setup, then **tell the agent the resulting IDs/names**
(client_id, scope name, group name, etc.). Mark each ✅ in your checklist
when complete.

---

## Tier 1 — Service Principal (unlocks 27.1, 27.7, 27.9)

### Why
Listings 27.1 and 27.7 grant catalog/schema/volume permissions to
`sp-retail-etl-prod`. Without an SP in the workspace, every `GRANT ... TO
\`sp-retail-etl-prod\`` statement fails with `PRINCIPAL_NOT_FOUND`.
Listing 27.9 (Lakeflow Job `run_as: service_principal_name`) needs the
same SP.

### Steps
1. **Create the SP** — Account admin → Service principals → "Add" →
   give it the name `sp-retail-etl-prod`. The account console returns an
   `application_id` (a GUID). **Save this.**

   - On Azure: this should be backed by an Azure AD app registration.
     Create the app registration first in the Azure portal, then add the
     SP to the Databricks account with the app registration's
     `application_id`.
   - Alternative without Azure: create a **Databricks-managed** SP
     (account console only), which is fine for testing the listings
     but not for the OAuth M2M flow (27.2/27.13).

2. **Assign the SP to the workspace** — Account admin → Workspaces →
   `<your workspace>` → Permissions → add the SP with **User** entitlement.

3. **Generate a client secret for the SP** — Account console → Service
   principals → `sp-retail-etl-prod` → Secrets → Generate secret. Copy
   it once (you can't view it again). **Save the secret value + the
   `client_id`** somewhere safe.

### What to tell the agent
- SP name (should be exactly `sp-retail-etl-prod` to match listings)
- SP's `application_id` (also called `client_id`)
- The client secret (only needed if you want 27.2/27.13 tested)

### Verification command (agent runs this)
```bash
databricks service-principals list --output json \
  | python3 -c "import sys, json; [print(p['displayName'], p['applicationId']) \
       for p in json.load(sys.stdin) if 'retail-etl' in p.get('displayName','').lower()]"
```

---

## Tier 2 — Databricks-backed secret scope (unlocks 27.4 partial)

### Why
Listing 27.4 is a cluster JSON config that resolves
`{{secrets/prod-sp/postgres-etl-password}}` at cluster start. Without
the scope + key, the cluster start fails with `SECRET_NOT_FOUND`. For
27.4 alone, an Azure-Key-Vault-backed scope is overkill — a
Databricks-backed scope is fine.

### Steps
1. **Create the scope** (workspace-level, you can do this yourself; no
   admin needed):

   ```bash
   set -a && source /Users/riteshmodi/books/new_spark/sparkbook/databricks/.env && set +a
   databricks secrets create-scope prod-sp
   ```

2. **Put two placeholder secrets in it**:

   ```bash
   echo -n "any-placeholder-value-fine-for-testing" \
     | databricks secrets put-secret prod-sp postgres-etl-password --string-value-stdin

   echo -n "another-placeholder-secret" \
     | databricks secrets put-secret prod-sp retail-etl-client-secret --string-value-stdin
   ```

3. **List to confirm**:

   ```bash
   databricks secrets list-secrets prod-sp
   # expects: postgres-etl-password and retail-etl-client-secret
   ```

### What to tell the agent
"Scope `prod-sp` exists in workspace, contains
`postgres-etl-password` and `retail-etl-client-secret`."

### What this unlocks
- 27.4 — partial. Cluster will resolve the secret at start time. We
  can't actually start a cluster that reads from a real Postgres without
  a Postgres host (Tier 4), but the secret-resolution path is exercised.
- 27.10 — line `pg_password = dbutils.secrets.get(scope="prod-retail-etl", key="retail-ops-pg-password")`
  will succeed and return the placeholder string. The chapter scope name
  differs (`prod-retail-etl` vs `prod-sp`). If you want to match the
  chapter exactly, create a second scope:

  ```bash
  databricks secrets create-scope prod-retail-etl
  echo -n "placeholder-pg-password" \
    | databricks secrets put-secret prod-retail-etl retail-ops-pg-password --string-value-stdin
  ```

### What this does NOT unlock
27.3 / 27.8 — those create an **Azure Key Vault-backed** scope, which
requires a real Azure KV resource. Skip those listings or do Tier 3 below.

---

## Tier 3 — `retail_analysts` group (unlocks 27.5 partial)

### Why
Listing 27.5's `GRANT USE CONNECTION ... TO retail_analysts` fails with
`PRINCIPAL_NOT_FOUND` if the group doesn't exist. The rest of the
listing (`CREATE CONNECTION`) needs a real Postgres host too.

### Steps (account admin)
1. Account console → Groups → Add → `retail_analysts`.
2. (Optional) Add your user account to it so you can verify access.

### What to tell the agent
"Group `retail_analysts` exists in account."

### Verification
```bash
databricks groups list --output json \
  | python3 -c "import sys, json; print([g['displayName'] for g in json.load(sys.stdin) if 'analyst' in g.get('displayName','').lower()])"
```

---

## Tier 4 — Real Postgres for UC Connection (unlocks 27.5 fully)

### Why
Listing 27.5 creates a UC Connection of `TYPE POSTGRESQL`. **UC
validates the connection at CREATE time** — it actually connects, lists
schemas, and fails if the host is unreachable or credentials are wrong.
So a fake host won't work, but **any reachable Postgres** will (it does
not have to be Azure-hosted to test the chapter's mechanics).

### Option A1 — Neon (recommended for testing, free, ≈5 min)

1. Go to **https://neon.tech** → sign in with GitHub/Google.
2. Create a project: name `retail-test`, region close to your Databricks
   workspace's region (AWS Frankfurt or Azure West Europe if shown).
3. Neon shows a connection string like:
   ```
   postgresql://<user>:<password>@<host>/<dbname>?sslmode=require
   ```
   Copy the **whole** string; you'll parse it below.
4. In Neon's SQL editor or via `psql`, create a sample table so the
   chapter's `SELECT FROM retail_ops_pg.public.orders` has data:
   ```sql
   CREATE TABLE public.orders (
     order_id    bigint primary key,
     customer_id bigint,
     last_updated timestamptz
   );
   INSERT INTO public.orders VALUES
     (1001, 1, now()),
     (1002, 2, now() - interval '1 day');
   ```

### Option A2 — Azure Database for PostgreSQL Flexible Server (matches chapter exactly, ≈$12/month)

1. Azure portal → Create resource → Azure Database for PostgreSQL
   flexible server → Burstable **B1ms** (~$12/month; sometimes free in
   trial subscriptions).
2. Public access. Add firewall rule for your Databricks workspace
   region, or set "Allow all" temporarily.
3. Database name `retail`. Create role `readonly_svc` with a password.
4. Create the same `public.orders` sample table as in A1.

### Common to both — put the password in a Databricks scope

Do this from your terminal (never paste passwords in chat):

```bash
# Create the scope if it doesn't exist
databricks secrets create-scope prod-sp 2>/dev/null || true

# Stdin avoids the password ever appearing in shell history
echo -n 'YOUR-POSTGRES-PASSWORD' \
  | databricks secrets put-secret prod-sp retail-ops-pg-password --string-value-stdin

# Confirm the key landed
databricks secrets list-secrets prod-sp
```

### What to tell the agent
- Postgres `host`
- `port` (usually 5432)
- `database` name
- `user`
- Confirmation `prod-sp` scope has `retail-ops-pg-password` set

The agent will then run listing 27.5 verbatim (substituting the host
and user). UC creates the Connection, the inline `password secret(...)`
syntax resolves at connect time, and `SELECT FROM retail_ops_pg.public.orders`
returns the sample rows.

---

## Tier 5 — Azure Key Vault scope (unlocks 27.3, 27.4, 27.8 fully)

### Why
Listings 27.3 and 27.8 create an Azure-Key-Vault-backed secret scope.
The chapter teaches this as the 2026 production-default pattern (KV
holds the secret; Databricks scope is just a pointer with an ACL).
Listing 27.4's `{{secrets/...}}` cluster-config resolution also reaches
into this scope.

### B1. Create the Key Vault (≈3 min)

1. Azure portal → **Create resource** → search "Key Vault" → Create.
2. Resource group: any (or new `retail-rg`).
3. Region: **same as your Databricks workspace** (West Europe based on
   your workspace URL `adb-7405613724515822.2.azuredatabricks.net`).
4. Name: must be globally unique. Try `retailprodkv-<3-random-chars>`.
   The chapter uses `retailprodkv`; substitute your suffix in all
   subsequent commands.
5. Permission model: **Azure role-based access control (Azure RBAC)**
   (the default since 2024).
6. Review + create.

### B2. Grant the Databricks workspace identity access (≈2 min)

For default (non-VNet-injected) workspaces, the workspace authenticates
to KV via Azure's first-party AzureDatabricks application (the same
`2ff814a6-3304-4ab8-85cb-cd0e6f879c1d` GUID from listing 27.2's OAuth
scope).

1. KV → **Access control (IAM)** → **+ Add → Add role assignment**.
2. Role: **Key Vault Secrets User**.
3. Members → **User, group, or service principal** → search
   **`AzureDatabricks`** → select the first-party app → Review + assign.

For VNet-injected workspaces, assign the role to the workspace's
managed identity instead (visible in the workspace's "Properties" pane
in Azure).

### B3. Put secrets in the vault (≈1 min)

KV → **Secrets** → **+ Generate/Import**:
- Name: `retail-ops-pg-password`
  Value: the Postgres password from Tier 4 (same value as the
  Databricks scope from A's commands)
- Optional: also add `retail-etl-client-secret` if you want to exercise
  the OAuth M2M path through the vault.

### B4. Create the KV-backed Databricks scope (≈1 min)

```bash
databricks secrets create-scope prod-retail-etl \
    --scope-backend-type AZURE_KEYVAULT \
    --backend-azure-keyvault '{
        "resource_id": "<full KV resource_id, e.g. /subscriptions/.../resourceGroups/.../providers/Microsoft.KeyVault/vaults/retailprodkv-abc>",
        "dns_name":    "<KV vault URI, e.g. https://retailprodkv-abc.vault.azure.net/>"
    }'

# Grant the SP read on the scope (listing 27.8 Step 3)
databricks secrets put-acl prod-retail-etl \
    --principal f7c4be0c-be04-43f5-985d-024c6cea5f08 \
    --permission READ

# Verify the secrets are visible
databricks secrets list-secrets prod-retail-etl
```

### What to tell the agent
- KV `resource_id` (full path — visible in KV → Overview → JSON View → `id`)
- KV `dns_name` (KV → Overview → "Vault URI")
- Confirm `Key Vault Secrets User` role granted to `AzureDatabricks`
- Confirm scope `prod-retail-etl` created with at least
  `retail-ops-pg-password`
- Confirm SP has READ ACL on the scope

The agent will then exercise:
- `dbutils.secrets.get(scope="prod-retail-etl", key="retail-ops-pg-password")`
  from a notebook (returns the KV value, redacted in logs)
- The `{{secrets/prod-retail-etl/retail-ops-pg-password}}` cluster-config
  resolution from listing 27.4 (cluster start succeeds; secret resolved)

---

## Tier 6 — GitHub OIDC federation (unlocks 27.6)

### Why
Listing 27.6 is a GitHub Actions workflow that uses **OIDC federated
credentials** — no client secret stored in GitHub. The chapter teaches
this as the 2026 default for CI/CD.

### C1. Create federated credentials in Entra (≈3 min)

1. Azure portal → **Microsoft Entra ID** → **App registrations** → click
   `sp-retail-etl-prod` (the same SP from Tier 1, application_id
   `f7c4be0c-be04-43f5-985d-024c6cea5f08`).
2. Left menu → **Certificates & secrets** → **Federated credentials**
   tab → **+ Add credential**.
3. Federated credential scenario: **GitHub Actions deploying Azure
   resources**.
4. Fill in:
   - **Organization**: your GitHub org/user (e.g. `your-org`)
   - **Repository**: the repo name (e.g. `retail-bundle`)
   - **Entity type**: **Environment**
   - **GitHub environment name**: `staging`
   - **Name**: `gh-staging` (any human-readable label)
5. **Add**.
6. Repeat for `prod` environment (separate federated credential).

This gives Entra the trust relationship to mint tokens for that
specific `repo:<org>/<repo>:environment:<env>` subject.

### C2. Create a GitHub repository + environments (≈3 min)

1. Create (or pick) a GitHub repo. Empty is fine.
2. Repo → **Settings** → **Environments** → **New environment** →
   create `staging` (and later `prod`).
3. In each environment → **Environment secrets** (not "Repository
   secrets") → add:
   - `AZURE_CLIENT_ID_STAGING` (or `_PROD`): the SP's application_id
     `f7c4be0c-be04-43f5-985d-024c6cea5f08`
   - `AZURE_TENANT_ID`: `771f1cf4-b1ac-4f2e-ad21-de39ea201e7e`
   - `AZURE_SUBSCRIPTION_ID`: visible in Azure portal → Subscriptions →
     the subscription holding the SP / workspace
4. Environment **variables** (separate from secrets):
   - `DATABRICKS_HOST_STAGING` (or `_PROD`):
     `https://adb-7405613724515822.2.azuredatabricks.net`

### C3. Commit the workflow file (≈2 min)

Copy listing 27.6 into your repo as
`.github/workflows/deploy-staging.yml` and commit. The workflow's
`environment: staging` trigger will use the staging federated credential
on the next push to main.

### C4. Trigger and verify

Either push to `main` or use the **Actions** tab → workflow →
"Run workflow" with `workflow_dispatch`. The
`azure/login@v2` step exchanges the GitHub OIDC token for an Azure AD
token without any client secret stored anywhere.

### What to tell the agent
- Repo URL + branch
- Confirmation the federated-credential trust is created on the SP
  (Entra → app registration → Federated credentials shows both
  environments)
- Confirmation that a workflow run completes the `azure/login@v2` step
  without static secrets

### Practical assessment
This is the most setup-heavy tier — three coordinated places (Entra,
GitHub repo, GitHub environments). Worth doing if you actually run
CI/CD against this workspace; skippable if you only want to validate
the chapter's pattern statically (the YAML already parses cleanly via
`yaml.safe_load`).

---

## Status snapshot — what's already validated

After the live execution session:

| Tier | Status | Evidence |
|---|---|---|
| 1 | ✅ done | SP `sp-retail-etl-prod` exists (`application_id = f7c4be0c-be04-43f5-985d-024c6cea5f08`); 8 GRANTs from 27.1/27.7 applied; M2M OAuth flow runs end-to-end; least-privilege enforcement proven live (granted schemas visible, ungranted schemas return `403 PERMISSION_DENIED`). Bugs A, B, D fixed in chapter docx. |
| 2 | ⚠ partial | Scope `prod-sp` needs to exist with keys `retail-ops-pg-password` + (optionally) `retail-etl-client-secret`. Quick `databricks secrets create-scope prod-sp` + two `put-secret` calls. |
| 3 | ❌ pending | Group `retail_analysts` — 30 sec in account console → User management → Groups. |
| 4 | ❌ pending | Postgres (Neon recommended — free, 5 min). See **Tier 4** above. |
| 5 | ❌ pending | Azure Key Vault + role assignment + KV-backed scope. See **Tier 5** above. |
| 6 | ❌ pending | GitHub OIDC trust + repo + workflow. Only do this if you genuinely run CI/CD. See **Tier 6** above. |
| 27.10 | ✅ done | Runnable variant (with substitutions for the missing infra) executed end-to-end in an earlier session. |
| 27.9 | ⚠ alt path | `servicePrincipal.user` role on the SP for `callritz@hotmail.com` blocks the human-deploys variant. The SP-creates-own-Job alternative is verified live and documented in the chapter docx. |

---

## Recommended order if doing more tiers

For the maximum coverage-per-minute:

1. **Tier 3 — Group** (30 sec, no cost) — unblocks the `GRANT … TO retail_analysts` line in 27.5.
2. **Tier 2 — Databricks-backed scope** (3 min, no cost) — unblocks `dbutils.secrets.get` reads against placeholder secrets.
3. **Tier 4 — Postgres via Neon** (5 min, free) — unblocks the full 27.5 `CREATE CONNECTION` + JDBC-style read pattern. Don't paste passwords in chat; use `databricks secrets put-secret --string-value-stdin`.
4. **Tier 5 — Azure Key Vault** (~10 min, ≈$0) — unblocks 27.3, 27.4, and the production form of 27.8. Hands-on with the AzureDatabricks first-party app permission model.
5. **Tier 6 — GitHub OIDC** (~15 min, no cost beyond a free GitHub repo) — unblocks 27.6. The most setup-heavy tier and the one most readers can skip.

Tiers 4 + 5 together let the chapter's worked example (§27.9) run end-to-end as written — Postgres reference pull through the KV-vended credential.

---

## When you've finished setup

Tell the agent which tiers are done and provide:

- (Tier 3) "`retail_analysts` group exists in account."
- (Tier 4) Postgres `host`, `port`, `database`, `user`. Don't paste the
  password; confirm it's in `prod-sp/retail-ops-pg-password`.
- (Tier 5) KV `resource_id` + KV `dns_name` + confirmation the
  `Key Vault Secrets User` role is granted to `AzureDatabricks`.
- (Tier 6) GitHub repo URL + branch + confirmation federated
  credentials are configured for both `staging` and `prod` environments.

The agent will then:
1. Verify each piece via the appropriate `databricks` / SQL call.
2. Run the chapter's listings verbatim — `CREATE CONNECTION`, `SELECT
   FROM retail_ops_pg.public.orders`, `GRANT USE CONNECTION TO
   retail_analysts`, `databricks secrets create-scope ...
   --scope-backend-type AZURE_KEYVAULT`, the `dbutils.secrets.get`
   reads, the `{{secrets/...}}` cluster-config resolution if a cluster
   is started.
3. For Tier 6: validate the workflow YAML, walk through what an actual
   run would do, but not push to your repo (the workflow is checked
   into your code, not the agent's).
4. Document any new chapter bugs found (likely candidates: connection
   URL format, KV resource_id format, OIDC subject-pattern syntax).
5. Skip tiers you didn't complete with a clear "tier N not
   provisioned" note in the README rather than fabricating results.

---

## Cleanup when done testing

```bash
# Drop the UC connection + grants
echo "DROP CONNECTION IF EXISTS retail_ops_pg" \
  | databricks sql query --warehouse-id <wh-id>   # via warehouse

# Drop the KV-backed scope
databricks secrets delete-scope prod-retail-etl

# Drop the Databricks-backed scope (Tier 2 placeholder)
databricks secrets delete-scope prod-sp

# Delete the Key Vault (Azure portal or `az keyvault delete`)
# Delete the Neon project (Neon dashboard)
# Remove the federated credential from the SP (Entra → app registration)
# Revoke the workspace IAM role assignment on the KV
# Rotate the SP secret if it was shared in chat
```
