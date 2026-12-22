# Contributing to OpsQuest

Levels in **OpsQuest** are pure JSON data files under `assets/levels/`.
You can add a new DevOps / SysAdmin mission without touching Dart engine code!

## Adding a new level (EN)

1. Pick a pack in `assets/levels/` (e.g., `04_docker.json`).
2. Add a JSON object with:
   - `id`, `module`, `order`, `xp`, `slaSeconds`
   - Bilingual fields (`{ "ru": "...", "en": "..." }`): `title`, `subtitle`, `incident`, `goal`, `debrief`, `realWorldTip`, `hints`
   - `quickChips`: tap-to-build helper commands for mobile
   - `solution`: exact command list that solves the level
   - `topology`: `nodes` (`x`/`y` from `0.0` to `1.0`) and `edges`
   - `env`: `files`, `services`, `processes`, `containers`, `dockerImages`, `dns`, `httpRules`
   - `winChecks`: declarative state checks (`file_contains`, `service_active`, `container_up`, `container_port`, `container_env`, `container_volume`, `http_ok`, etc.)
3. Run the validator:
   ```bash
   flutter test
   ```
   Every level is automatically tested to verify it **starts unsolved** and **passes with its `solution`**.
4. Open a Pull Request!

---

## Как добавить новый уровень (RU)

1. Открой нужный файл в `assets/levels/` (например, `04_docker.json`).
2. Добавь JSON-объект со всеми полями (`ru` и `en`), начальным состоянием (`env`), топологией (`topology`), подсказками (`hints`), `quickChips`, эталонным решением (`solution`) и проверками победы (`winChecks`).
3. Проверь командой:
   ```bash
   flutter test
   ```
4. Отправь Pull Request!
