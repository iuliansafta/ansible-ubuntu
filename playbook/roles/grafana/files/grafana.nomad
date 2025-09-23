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
        GF_PATHS_CONFIG = "/etc/grafana/grafana.ini"
        GF_PATHS_PROVISIONING = "/etc/grafana/provisioning"
        GF_PATHS_DATA = "/var/lib/grafana"
        GF_PATHS_LOGS = "/var/log/grafana"
      }

      # Mount host volumes for configuration and dashboards
      volume_mount {
        volume      = "grafana-config"
        destination = "/etc/grafana"
      }

      # Mount data volume for persistence
      volume_mount {
        volume      = "grafana-data"
        destination = "/var/lib/grafana"
      }

      # Resource limits
      resources {
        cpu    = 500   # MHz
        memory = 512   # MB
      }
    }

    # Host volume for configuration files
    volume "grafana-config" {
      type            = "host"
      source          = "grafana-config"
      read_only       = true
    }

    # Host volume for data persistence
    volume "grafana-data" {
      type            = "host"
      source          = "grafana-data"
      read_only       = false
    }
  }
}
