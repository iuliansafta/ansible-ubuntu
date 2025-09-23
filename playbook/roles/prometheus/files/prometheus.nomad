job "prometheus" {
  type = "service"
  datacenters = ["dc1"]

  group "prometheus" {
    count = 1

    constraint {
      attribute = "${attr.kernel.name}"
      value     = "linux"
    }

    network {
      mode = "bridge"
      port "prometheus" {
        static = 9090
        to = 9090
      }
    }

    service {
      name = "prometheus"
      port = "prometheus"
      provider = "nomad"
      tags = [
        "traefik.enable=true",
        "traefik.http.routers.prometheus.rule=Host(`prometheus.iulian.cloud`)",
        "traefik.http.routers.prometheus.tls=true",
        "traefik.http.routers.prometheus.tls.certresolver=iuliancloud",
        "traefik.http.routers.prometheus.entrypoints=websecure",
        "traefik.http.services.prometheus.loadbalancer.server.port=9090"
      ]
      check {
        name     = "prometheus_ui port alive"
        type     = "http"
        path     = "/-/healthy"
        interval = "10s"
        timeout  = "2s"
        port     = "prometheus"
      }
    }

    task "prometheus" {
      driver = "containerd-driver"

      config {
        image = "docker.io/prom/prometheus:v2.55.0"
        args = [
          "--config.file=/etc/prometheus/prometheus.yml",
          "--storage.tsdb.path=/prometheus",
          "--web.listen-address=0.0.0.0:9090",
          "--storage.tsdb.retention.time=15d",
          "--web.enable-lifecycle",
          "--log.level=info"
        ]
      }

      env {
        PROMETHEUS_RETENTION = "15d"
      }

      # Mount host volumes for configuration and data
      volume_mount {
        volume      = "prometheus-config"
        destination = "/etc/prometheus"
        read_only   = true
      }

      volume_mount {
        volume      = "prometheus-data"
        destination = "/prometheus"
      }

      # Resource limits
      resources {
        cpu    = 1000  # MHz
        memory = 2048  # MB - Increased for startup stability
      }
    }

    # Host volume for configuration files
    volume "prometheus-config" {
      type      = "host"
      source    = "prometheus-config"
      read_only = true
    }

    # Host volume for data persistence
    volume "prometheus-data" {
      type      = "host"
      source    = "prometheus-data"
      read_only = false
    }

    # Restart policy for startup issues
    restart {
      attempts = 5
      interval = "5m"
      delay    = "30s"
      mode     = "fail"
    }

    # Update strategy
    update {
      max_parallel     = 1
      min_healthy_time = "30s"
      healthy_deadline = "5m"
      progress_deadline = "10m"
    }
  }

  group "node-exporter" {
    count = 1

    constraint {
      attribute = "${attr.kernel.name}"
      value     = "linux"
    }

    network {
      mode = "host"
      port "node_exporter" {
        static = 9100
      }
    }

    service {
      name = "node-exporter"
      port = "node_exporter"
      provider = "nomad"
      tags = ["monitoring", "node-exporter"]
      check {
        type     = "http"
        path     = "/metrics"
        interval = "10s"
        timeout  = "3s"
        port     = "node_exporter"
      }
    }

    task "node-exporter" {
      driver = "raw_exec"

      config {
        command = "/usr/local/bin/node_exporter"
        args = [
          "--web.listen-address=:9100"
        ]
      }

      resources {
        cpu    = 200  # MHz
        memory = 256  # MB
      }
    }
  }
}
