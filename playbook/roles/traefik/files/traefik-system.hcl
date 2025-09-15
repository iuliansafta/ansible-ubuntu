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

# Uncomment for Let's Encrypt
# certificatesResolvers:
#   letsencrypt:
#     acme:
#       email: your-email@domain.com
#       storage: /data/acme.json
#       httpChallenge:
#         entryPoint: web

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

      # Resource limits
      resources {
        cpu    = 500  # MHz
        memory = 256  # MB
      }

      # Optional: Create ACME data directory for Let's Encrypt
      # template {
      #   data = ""
      #   destination = "local/data/.gitkeep"
      # }
    }
  }
}
