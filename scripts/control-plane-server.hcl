job "control-plane-server" {
  type        = "service"
  datacenters = ["dc1"]

  group "control-plane" {
    count = 1

    network {
      mode = "bridge"
      port "grpc" {
        static = 50051
        to     = 50051
      }
    }

    service {
      name     = "control-plane-server"
      port     = "grpc"
      provider = "nomad"

      tags = [
        "traefik.enable=true",

        "traefik.tcp.routers.control-plane.rule=HostSNI(`control-panel.iulian.cloud`)",
        "traefik.tcp.routers.control-plane.entrypoints=grpc",
        "traefik.tcp.routers.control-plane.tls.certresolver=iuliancloud",
        "traefik.tcp.services.control-plane.loadbalancer.server.port=50051"
      ]

      check {
        type          = "tcp"
        port          = "grpc"
        grpc_service  = "controlplane.ControlPlane"
        interval      = "5s"
        timeout       = "2s"
      }
    }

    task "server" {
      driver = "containerd-driver"
      config {
        image = "ghcr.io/iuliansafta/control-plane:main"
        args  = ["--nomad=http://37.59.30.51:4646"]
      }
      env {
        NOMAD_ADDR = "http://37.59.30.51:4646"
        GRPC_PORT  = "50051"
      }
      resources {
        cpu    = 1000
        memory = 1024
      }
    }
  }
}
