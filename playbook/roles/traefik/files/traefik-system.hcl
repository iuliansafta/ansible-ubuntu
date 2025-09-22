job "traefik" {
  type = "system"
  datacenters = ["dc1"]

  group "traefik" {
    constraint {
      attribute = "${attr.kernel.name}"
      value     = "linux"
    }

    network {
      mode = "bridge"
      // DNS configuration to fix ACME certificate issues
      dns {
        servers = ["1.1.1.1", "8.8.8.8"]
      }
      port "http" {
        static = 80
        to = 80
      }
      port "https" {
        static = 443
        to = 443
      }
      port "api" {
        static = 8080
        to = 8080
      }
      port "metrics" {
        static = 8082
        to = 8082
      }
    }

    service {
      name = "traefik"
      port = "api"
      provider = "nomad"
      tags = [
        "traefik",
        "reverse-proxy",
        "load-balancer"
      ]
      check {
        type     = "http"
        path     = "/ping"
        interval = "10s"
        timeout  = "3s"
        port     = "api"
      }
    }

    task "traefik" {
      driver = "containerd-driver"

      config {
        image = "docker.io/library/traefik:v3.5"

        args = [
          "--configFile=/local/traefik.yml"
        ]
      }

      env {
        CF_DNS_API_TOKEN = "OISzWMw4koJyzev_laryWmLv_QWoJsvuRiiOjwvs"
      }

      # Generate Traefik configuration dynamically
      template {
        data = <<EOH
# Traefik static configuration
api:
  dashboard: true
  insecure: true

ping: {}

entryPoints:
  web:
    address: ":80"
  websecure:
    address: ":443"
  grpc:
    address: ":50051"

providers:
  nomad:
    endpoint:
        address: "http://{{ env "NOMAD_IP_api" }}:4646"
    exposedByDefault: false

  consulCatalog:
    endpoint:
        address: "{{ env "NOMAD_IP_api" }}:8500"
    exposedByDefault: false

# Logging
log:
  level: INFO

accessLog: {}

# Metrics for Prometheus
metrics:
  prometheus:
    address: ":8082"
    addEntryPointsLabels: true
    addServicesLabels: true

# Cloudflare ACME configuration
certificatesResolvers:
  iuliancloud:
    acme:
      email: iulian.safta@gmail.com
      storage: acme.json
      dnsChallenge:
        provider: cloudflare

# Uncomment for HTTP to HTTPS redirect
# entryPoints:
#   web:
#     address: ":80"
#     http:
#       redirections:
#         entrypoint:
#           to: websecure
#           scheme: https
EOH
        destination = "local/traefik.yml"
      }

      # Resource limits - increased for ACME operations
      resources {
        cpu    = 1000  # MHz
        memory = 512   # MB
      }

      # Optional: Create ACME data directory for Let's Encrypt
      # template {
      #   data = ""
      #   destination = "local/data/.gitkeep"
      # }
    }
  }
}
