job "grafana" {
  type = "service"
  datacenters = ["dc1"]

  group "grafana" {
    count = 1

    constraint {
      attribute = "${attr.kernel.name}"
      value     = "linux"
    }

    network {
      mode = "bridge"
      port "grafana" {
        to = 3000
      }
    }

    service {
      name = "grafana"
      port = "grafana"
      provider = "nomad"
      tags = [
        "traefik.enable=true",
        "traefik.http.routers.grafana.rule=Host(`monitoring.iulian.cloud`)",
        "traefik.http.routers.grafana.tls=true",
        "traefik.http.routers.grafana.tls.certresolver=iuliancloud",
        "traefik.http.routers.grafana.entrypoints=websecure",
        "traefik.http.services.grafana.loadbalancer.server.port=3000"
      ]
      check {
        type     = "http"
        path     = "/api/health"
        interval = "10s"
        timeout  = "3s"
        port     = "grafana"
      }
    }

    task "grafana" {
      driver = "containerd-driver"

      config {
        image = "docker.io/grafana/grafana:11.4.0"
      }

      env {
        GF_SECURITY_ADMIN_PASSWORD = "admin123"
        GF_SERVER_DOMAIN = "monitoring.iulian.cloud"
        GF_SERVER_ROOT_URL = "https://monitoring.iulian.cloud"
        GF_INSTALL_PLUGINS = ""
      }

      # Grafana configuration via environment variables
      # Data persistence handled by container

      # Resource limits
      resources {
        cpu    = 500   # MHz
        memory = 512   # MB
      }
    }

    # No persistent volumes - using container storage
  }
}
