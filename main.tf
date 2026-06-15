module "network" {
  source = "./modules/network"
  name   = "elk"
}

module "elasticsearch" {
  source = "./modules/container"

  name         = "elk-elasticsearch"
  image        = "docker.elastic.co/elasticsearch/elasticsearch:${var.elastic_version}"
  network_name = module.network.name

  env = [
    "discovery.type=single-node",     # single master/data node, no cluster bootstrap checks
    "ES_JAVA_OPTS=-Xms512m -Xmx512m", # cap heap so it doesn't take the default 50% of host RAM
    # Security on: required by the Kibana Security/SIEM app (auth + API keys).
    # HTTP stays plain (no TLS) — local learning setup only.
    "xpack.security.enabled=true",
    "xpack.security.transport.ssl.enabled=false", # single node — no node-to-node traffic to encrypt
    "xpack.security.authc.api_key.enabled=true",  # detections/alerting create API keys internally
    "ELASTIC_PASSWORD=${var.elastic_password}",   # bootstrap password for the elastic superuser
    # Self-monitoring: cluster collects its own metrics into .monitoring-* indices
    # (legacy internal collection — fine for local; production uses Elastic Agent/Metricbeat).
    "xpack.monitoring.collection.enabled=true",
    # Start with a 30-day trial license (platinum features) instead of basic.
    # Data is ephemeral, so each recreate is a new cluster with a fresh trial.
    "xpack.license.self_generated.type=trial",
  ]

  internal_port = 9200
  external_port = var.elasticsearch_port
}

# Kibana is not allowed to connect to ES as a superuser, and the kibana_system
# user's password can only be set through the ES API once the cluster is up —
# a chicken-and-egg no Terraform resource expresses, hence local-exec.
resource "terraform_data" "kibana_system_password" {
  # Re-run whenever the ES container (= fresh empty cluster) or the password changes.
  triggers_replace = [module.elasticsearch.id, var.kibana_system_password]

  provisioner "local-exec" {
    command = <<-EOT
      for i in $(seq 1 60); do
        if curl -s -u 'elastic:${var.elastic_password}' \
             -X POST 'http://localhost:${var.elasticsearch_port}/_security/user/kibana_system/_password' \
             -H 'Content-Type: application/json' \
             -d '{"password":"${var.kibana_system_password}"}' | grep -q '^{}'; then
          exit 0
        fi
        sleep 2
      done
      echo 'timed out waiting for ES to set kibana_system password' >&2
      exit 1
    EOT
  }
}

module "kibana" {
  source = "./modules/container"

  # Don't start Kibana until its ES credentials actually work.
  depends_on = [terraform_data.kibana_system_password]

  name         = "elk-kibana"
  image        = "docker.elastic.co/kibana/kibana:${var.elastic_version}"
  network_name = module.network.name

  env = [
    # Kibana reaches Elasticsearch by container name over the shared network.
    "ELASTICSEARCH_HOSTS=http://${module.elasticsearch.name}:9200",
    "ELASTICSEARCH_USERNAME=kibana_system",
    "ELASTICSEARCH_PASSWORD=${var.kibana_system_password}",
    # Fixed session-encryption key so logins survive Kibana restarts.
    "XPACK_SECURITY_ENCRYPTIONKEY=elk-local-dev-only-session-key-not-secret",
    # Disable usage/telemetry collection and hide the opt-in prompt.
    "TELEMETRY_OPTIN=false",
    "TELEMETRY_ALLOWCHANGINGOPTINSTATUS=false",
    # Stack Monitoring's alerting needs this key (32+ chars) or its API errors out.
    # Local dev only — not a real secret on a no-security stack.
    "XPACK_ENCRYPTEDSAVEDOBJECTS_ENCRYPTIONKEY=elk-local-dev-only-encryption-key-not-secret",
  ]

  internal_port = 5601
  external_port = var.kibana_port
}

# Kibana's stored default auto-refresh interval lives in the .kibana saved-objects
# index, which is wiped on every recreate — so set it through the Kibana API once
# Kibana is up, the same chicken-and-egg pattern as the kibana_system password.
# The POST doubles as the readiness check: it returns "settings" only when Kibana
# core (incl. saved-object migrations) is ready, otherwise we retry.
# 60000 ms = 1 min, active. Stack Monitoring hardcodes a 10s refresh and only
# honors this setting when `value` is changed (which we do). Users can still pick a
# different interval in the UI — this only changes the default.
resource "terraform_data" "kibana_default_refresh" {
  depends_on = [module.kibana]

  # Re-run whenever Kibana (= fresh empty .kibana index) is recreated.
  triggers_replace = [module.kibana.id]

  provisioner "local-exec" {
    command = <<-EOT
      for i in $(seq 1 18); do
        if curl -s -u 'elastic:${var.elastic_password}' \
             -X POST 'http://localhost:${var.kibana_port}/api/kibana/settings' \
             -H 'kbn-xsrf: true' \
             -H 'Content-Type: application/json' \
             -d '{"changes":{"timepicker:refreshIntervalDefaults":"{\"pause\":false,\"value\":60000}"}}' \
             | grep -q '"settings"'; then
          echo 'Kibana default refresh interval set to 1m'
          exit 0
        fi
        echo "attempt $i/18: Kibana not ready yet — retrying in 10s"
        sleep 10
      done
      echo 'timed out after 3m waiting for Kibana to accept the refresh-interval setting' >&2
      exit 1
    EOT
  }
}
