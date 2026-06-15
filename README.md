# elk — local Elasticsearch + Kibana 9 via Terraform

Spins up a single-node Elasticsearch 9 (one master/data node) and Kibana 9 as local Docker containers, with a 30-day trial license and self-monitoring enabled. Security is **on** (required by the Kibana Security/SIEM app) but over plain HTTP — no TLS. Data is ephemeral. A throwaway learning stack, never for real data.

Kibana login: **elastic** / **elastic** (defaults — override `elastic_password` / `kibana_system_password` in a `*.local.tfvars`).

## Prerequisites

- Docker Desktop **running** (`docker info` should succeed)
- Terraform `~> 1.14` (1.14.x — pinned in `versions.tf`)

## Run

All commands from this folder (`elk/`):

```bash
terraform init             # first time only — downloads the kreuzwerker/docker provider
terraform plan -out=tfplan # preview: 2 images, 2 containers, 1 network
terraform apply tfplan     # apply exactly what was reviewed
```

First apply downloads ~2 GB of images and takes a few minutes; later applies reuse the local image cache and take ~30 seconds.

Host ports default to 9200/5601 — override with e.g. `terraform plan -var elasticsearch_port=19200 -var kibana_port=15601 -out=tfplan`.

Then verify:

```bash
curl -u elastic:elastic http://localhost:9200                   # JSON with version 9.4.2
curl -u elastic:elastic 'http://localhost:9200/_cluster/health?pretty'  # "status": "green"
open http://localhost:5601                  # Kibana UI (takes ~30s after apply) — log in as elastic
```

## Destroy

```bash
terraform destroy
```

Removes the containers and network. All indexed data is lost (ephemeral by design). The images stay in the local Docker cache (`keep_locally = true`), so the next apply is fast — remove them with `docker rmi` if you want the disk space back.

## Layout

```
tf-elk/
├── versions.tf, variables.tf, main.tf, outputs.tf   # root — wires the modules
└── modules/
    ├── network/     # docker_network — shared network so Kibana resolves ES by container name
    └── container/   # docker_image + docker_container — called twice (elasticsearch, kibana)
```

Pinned version lives in `variables.tf` (`elastic_version`, default `9.4.2`). State is local (`terraform.tfstate` in this folder, gitignored) — no S3 backend, since this stack only exists on your machine.
