# Docker Debug Guide

Practical troubleshooting for agents and developers running OpenClaw or related stacks in Docker.

## Quick health check

Run these first. Successful output is described after each command.

```bash
docker version
docker info
docker ps -a
```

| Command | Success looks like |
|---------|-------------------|
| `docker version` | Client and Server sections both present; no "Cannot connect" error |
| `docker info` | Shows Storage Driver, CPUs, Memory; no fatal errors at top |
| `docker ps -a` | Table of containers (empty table is OK if nothing is running) |

## สถานะคอนเทนเนอร์ (Container status)

### List and inspect

```bash
docker ps
docker ps -a --filter "name=openclaw"
docker inspect <container_id_or_name>
docker logs <container_id_or_name> --tail 100
docker logs <container_id_or_name> -f
```

- **`docker ps`** — running containers only.
- **`docker ps -a`** — includes stopped/exited containers (check `STATUS` column).
- **`docker logs --tail 100`** — last 100 lines without following.
- **`docker logs -f`** — follow live (Ctrl+C to stop).

### Restart and recreate

```bash
docker restart <name>
docker compose restart
docker compose down
docker compose up -d
docker compose up -d --build
```

Use **`restart`** for a quick bounce. Use **`down` then `up -d --build`** when images or env changed.

## Compose workflows

```bash
docker compose config
docker compose ps
docker compose logs
docker compose logs <service_name> --tail 200
```

| Issue | Command | What to look for |
|-------|---------|------------------|
| Invalid YAML/env | `docker compose config` | Syntax errors, unresolved `${VAR}` |
| Service not up | `docker compose ps` | `Exit` or `unhealthy` state |
| App crash | `docker compose logs <service>` | Stack traces, "ECONNREFUSED", OOM |

## เครือข่าย (Network issues)

```bash
docker network ls
docker network inspect <network_name>
docker exec -it <container> ping -c 3 <host>
docker exec -it <container> wget -qO- http://<service>:<port>/health
```

Common fixes:

- Services on different compose projects may not share a network — use an external network or single compose file.
- Wrong hostname: use the **service name** from `docker-compose.yml`, not `localhost`, from inside containers.
- Port not published: check `ports:` mapping (`0.0.0.0:8080:8080`).

```bash
docker compose down
docker network prune
docker compose up -d
```

## ดิสก์และ resource (Disk & resources)

```bash
docker system df
docker system prune -f
docker volume ls
docker volume inspect <volume_name>
```

- **No space left on device** — run `docker system prune` (removes unused images/containers; confirm before production).
- **Container exits immediately** — check `docker logs` and `docker inspect` → `State.ExitCode`.

## WSL / Docker Desktop (Windows)

```powershell
wsl --status
wsl -l -v
```

- Ensure the default WSL distro is running (Docker Desktop depends on it).
- Restart Docker Desktop from the tray if `docker ps` hangs or returns "pipe" errors.
- Set `DOCKER_HOST` only when using a remote daemon; local Desktop usually needs it unset.

## Agent checklist

1. Capture exact error text from logs (`docker compose logs --tail 50`).
2. Confirm container is running (`docker ps` / `docker compose ps`).
3. Validate compose config (`docker compose config`).
4. Test connectivity from inside the app container (`docker exec`).
5. Restart or rebuild only after env/image changes are confirmed.

## Related

- Environment variables: run `scripts/check-env.ps1` on Windows hosts.
- OpenRouter / API keys: see `references/openrouter-config.md`.
