# Jenkins Local Stack (Linux Pipeline Compatible)

This stack runs Jenkins in a Linux container with:
- Node.js 20 + npm
- Docker CLI + Docker Compose plugin
- Git and curl
- Docker-in-Docker sidecar for Linux `sh` pipeline commands

## Start

```bash
docker compose -f jenkins/docker-compose.jenkins.yml up -d --build
```

## Get Initial Admin Password

```bash
docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword
```

## Open Jenkins

- http://localhost:8080

## Stop

```bash
docker compose -f jenkins/docker-compose.jenkins.yml down
```

## Reset All Jenkins Data

```bash
docker compose -f jenkins/docker-compose.jenkins.yml down -v
```
