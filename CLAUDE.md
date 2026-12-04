# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

# mono_short_url

Monorepo szkoleniowe z dwiema **niezależnymi** częściami. Kod aplikacji ich nie łączy, więc zmiany trzymaj
w jednej części, chyba że zadanie wprost obejmuje obie.

- `api/` — skracacz linków (FastAPI + SQLite, `uv`) plus lokalny stos logów (Loki, Alloy, Grafana) w Dockerze.
  Szczegóły: `api/CLAUDE.md`.
- `azure-deploy/` — płaski root module Terraform dla ograniczonej demo Azure (jedna istniejąca RG, polityki,
  limit 1 VM `Standard_B1s`). Szczegóły i zasady bezpieczeństwa: `azure-deploy/CLAUDE.md`.

Przed pracą w danej części przeczytaj jej `CLAUDE.md`. Ustawienia, hooki, agenci (`api-reviewer`, `tf-reviewer`)
i skille (`/api-review`, `/plan-review`) są w `api/.claude/` i `azure-deploy/.claude/`, więc działają tylko,
gdy Claude Code jest uruchomiony w tym podkatalogu, a nie w korzeniu repo.

Odpowiadaj po polsku, zwięźle.

## Komendy

```bash
# API (z katalogu api/)
uv sync
uv run python check.py                                       # ruff check + ruff format --check + pytest (≥90% pokrycia gałęzi); to samo robi CI
uv run pytest tests/test_main.py::test_create_and_redirect   # jeden test

# Terraform (z katalogu azure-deploy/; wymaga zmiennych ARM_* i TF_VAR_*)
terraform init
terraform fmt -check -recursive -diff && terraform validate
terraform plan
python3 scripts/check.py [--fix]                             # ruff + terraform fmt (+ validate, jeśli jest .terraform/)

# Cały stos Dockera (z korzenia repo): API :8000, Grafana :3000 (porty tylko na 127.0.0.1)
docker compose up -d --build
```

## Rzeczy, które obejmują kilka plików

- Główny `docker-compose.yml` tylko `include`-uje `api/docker-compose.yml`. Alloy zbiera logi kontenerów
  z projektu compose `short-url` (filtr po etykiecie) i wysyła je do Loki; Grafana ma provisioning źródła danych
  i dashboardu z `api/monitoring/grafana/`. Zmiana nazwy projektu compose albo usługi `api` psuje ten filtr.
- `api/Dockerfile` kopiuje jawnie tylko `main.py config.py db.py`. Nowy moduł aplikacji trzeba tam dopisać.
  Wersje `uv` (0.12.17) i Pythona (3.13) są przypięte jednakowo w `Dockerfile`, `ci.yaml` i `.devcontainer/post-create.sh`.
- Stan Terraform (`azure-deploy/terraform.tfstate`) jest **w repo**. `cd.yaml` (ręczny `workflow_dispatch`) robi
  plan, a apply dopiero po zatwierdzeniu w środowisku `production`, po czym commituje stan z powrotem na `main`.
  Nie edytuj tego pliku ręcznie.
- CI (`.github/workflows/ci.yaml`, PR i push do `main`): job `api` (`check.py`), `fmt + validate` dla Terraform
  i `trivy config` (na razie tylko raport). `codex-review.yaml` recenzuje PR-y według `azure-deploy/CLAUDE.md`,
  więc zmiana zasad w tym pliku zmienia też kryteria recenzji.
- `main` jest chroniony (`.github/rulesets/protect-main.json`): zmiany przez PR z jednym zatwierdzeniem.

## Synchronizacja instrukcji

Te same zasady są zapisane równolegle dla Claude Code i Copilota. Zmieniając konwencje albo automatyzację,
aktualizuj razem:

- API: `api/CLAUDE.md`, `api/.claude/` (agent, skill, hooki), `api/.github/` (instrukcje, hooki, agent, skill).
- Terraform: `azure-deploy/CLAUDE.md`, `azure-deploy/.claude/`, `azure-deploy/.github/`, `azure-deploy/INSTRUKCJE.md`
  (instrukcja dla kursanta) oraz `.github/agents/tf-reviewer.agent.md`.
- Całość repo: `.github/copilot-instructions.md` i ten plik.
