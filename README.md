<p align="center">
  <img src="assets/icon/opsquest_icon.png" width="110" alt="OpsQuest Icon" />
</p>

# OpsQuest

**Interactive DevOps & SysAdmin game simulator for Android (RU / EN).**
**Интерактивная игра-тренажёр по DevOps и системному администрированию для Android (RU / EN).**

Learn Linux, systemd, networking, Nginx, Docker, Docker Compose, rollbacks, and on-call incident response right on your phone — **100% offline**, with a live animated infrastructure map, built-in mobile config editor, and tap-to-build command chips.

---

## Features / Возможности

- **Bilingual (RU / EN):** instant switcher right on the home and mission screens.
- **3 Difficulty Modes / 3 уровня сложности:**
  - **Trainee / Стажёр (Easy):** highlighted faults, quick command chips, automatic command explanations, no timer.
  - **Practitioner / Практик (Normal):** symptoms & goal only, optional hints (-1★), light chips.
  - **On-Call Engineer / Инженер (Hard):** raw terminal focus, SLA countdown timer, +50% XP.
- **Live Animated Topology Map:** tap any node to inspect status, ports, metrics, logs, and watch traffic turn green as you fix incidents.
- **Mobile-Friendly Terminal:** one-tap command chips, history recall, and a built-in config editor (`edit` / `nano`) for `nginx.conf`, `docker-compose.yml`, `/etc/hosts`, etc.
- **State-Based Validation:** multiple valid solutions accepted (edit files visually, use `sed`, or redirect with `echo`).
- **12 Handcrafted Missions across 5 Modules:**
  1. **Linux & Files:** log hunting (`grep`), disk full (`df`/`du`/`rm`), permissions (`chmod +x`)
  2. **Processes & systemd:** crashed unit (`systemctl`/`journalctl`), runaway CPU (`ps`/`kill -9`)
  3. **Networking & Nginx:** `502 Bad Gateway` (`ss -tulpn`/`nginx -s reload`), broken DNS (`dig`/`/etc/hosts`)
  4. **Docker & Compose:** `docker run -p`, CrashLoop missing `ENV` (`docker logs`), Compose DNS + persistent volume
  5. **CI/CD & On-Call:** production release rollback (`git log`/image tag), OOMKill `137` memory limit & `docker image prune`
- **Ops Academy / Теория (32 lessons across 8 `roadmap.sh/devops` stages, RU/EN):** Linux OS & distros, filesystem, interactive `chmod rwx` calculator, Bash, `awk/sed/jq/cron/tmux`, processes & `systemd`, Git & workflows, OSI/TCP-IP, DNS/HTTP, SSH/firewalls, TLS/Nginx/Caddy, load balancing, Docker/Dockerfile/Compose, Cloud (AWS/GCP/Azure/Hetzner), Terraform/OpenTofu, Ansible, Secrets (Vault/SOPS), CI/CD, Deployment Strategies (Blue-Green/Canary), Kubernetes & Helm, GitOps (ArgoCD) & Service Mesh, Prometheus/Grafana, ELK/Loki & Tracing, SRE/SLO/Post-mortems, Python/Go, DB Backups (3-2-1), and KVM/RAID/LVM — complete with search, bookmarks, visual diagrams, quizzes & copyable commands!
- **Built-in Cheat Sheet / Шпаргалка** (copy on tap), custom launcher icon, bottom navigation bar (`Play` / `Academy` / `Commands`), circular mastery progress ring & persistent XP / Stars / Ranks.
- **Community-Friendly JSON Levels:** add new levels via Pull Request — see [CONTRIBUTING.md](CONTRIBUTING.md).

---

## Download APK / Скачать APK

GitHub Actions automatically builds `app-release.apk` on every push to `main` and attaches it to Releases on `v*` tags:
1. Open the **Actions** tab (or **Releases**) in this repository.
2. Download `OpsQuest-android-apk` (`app-release.apk`).
3. Install on your Android phone (allow *Install unknown apps* if prompted).

---

## Build Locally / Сборка локально

```bash
flutter pub get
flutter test           # validates all 12 JSON levels automatically
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

---

## Architecture / Архитектура

```text
lib/
  core/        # Models, RU/EN i18n, theme, SharedPreferences progress store
  engine/      # Virtual filesystem, command simulator, state validator, JSON loader
  ui/          # Home, Missions map, Game screen, Animated Topology, Editor, Debrief, Cheat Sheet
assets/
  levels/      # Declarative bilingual JSON mission packs (easy to extend via PR!)
test/
  levels_validation_test.dart
```

---

## License

MIT — see [LICENSE](LICENSE).
