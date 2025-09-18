job "web-demo" {
  datacenters = ["dc1"]
  type = "service"

  group "demo" {
    count = 2

    network {
      port "http" {
        to = 80
      }
    }

    service {
      name = "web-demo"
      port = "http"

      tags = [
        # Enable Traefik for this service
        "traefik.enable=true",

        # custom domain
        # "traefik.http.routers.demo.rule=Host(`demo.yourdomain.com`)",

        # entrypoint (port 80)
        "traefik.http.routers.demo.entrypoints=web",

        # when SSL is configured
        # "traefik.http.routers.demo-secure.rule=Host(`demo.yourdomain.com`)",
        # "traefik.http.routers.demo-secure.entrypoints=websecure",
        # "traefik.http.routers.demo-secure.tls.certresolver=letsencrypt",

        # LB configuration
        "traefik.http.services.demo.loadbalancer.server.port=${NOMAD_PORT_http}",
        "traefik.http.services.demo.loadbalancer.healthcheck.path=/",
        "traefik.http.services.demo.loadbalancer.healthcheck.interval=30s",
      ]

      check {
        type     = "http"
        path     = "/"
        interval = "10s"
        timeout  = "3s"
        port     = "http"
      }
    }

    task "nginx" {
      driver = "containerd-driver"

      config {
        image = "nginx:alpine"
        runtime = "io.containerd.kata.v2"
        ports = ["http"]
      }

      # Custom nginx configuration
      template {
        data = <<EOH
<!DOCTYPE html>
<html>
<head>
    <title>Nomad + Kata + Traefik Demo</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            margin: 40px;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
        }
        .container {
            background: rgba(255,255,255,0.1);
            padding: 30px;
            border-radius: 10px;
            backdrop-filter: blur(10px);
        }
        .info { background: rgba(0,0,0,0.2); padding: 15px; border-radius: 5px; margin: 10px 0; }
    </style>
</head>
<body>
    <div class="container">
        <h1>Nomad + Kata + Traefik Demo</h1>
        <div class="info">
            <strong>Allocation ID:</strong> {{ env "NOMAD_ALLOC_ID" }}<br>
            <strong>Node:</strong> {{ env "NOMAD_NODE_NAME" }}<br>
            <strong>Port:</strong> {{ env "NOMAD_PORT_http" }}<br>
            <strong>Runtime:</strong> Kata Containers (VM-based)<br>
            <strong>Proxy:</strong> Traefik<br>
        </div>
    </div>
</body>
</html>
EOH
        destination = "local/index.html"
      }

      template {
        data = <<EOH
server {
    listen 80;
    server_name _;

    location / {
        root /usr/share/nginx/html;
        try_files $uri $uri/ /index.html;
    }

    # Health check endpoint
    location /health {
        access_log off;
        return 200 "healthy\n";
        add_header Content-Type text/plain;
    }
}
EOH
        destination = "local/nginx.conf"
      }

      config {
        mounts = [
          {
            type = "bind"
            source = "local/index.html"
            target = "/usr/share/nginx/html/index.html"
          },
          {
            type = "bind"
            source = "local/nginx.conf"
            target = "/etc/nginx/conf.d/default.conf"
          }
        ]
      }

      resources {
        cpu    = 200
        memory = 128
      }
    }
  }
}
