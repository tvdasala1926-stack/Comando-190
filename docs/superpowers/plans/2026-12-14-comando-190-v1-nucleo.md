# Comando 190 — Plano 1: Núcleo jogável + APK

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Jogo Android instalável com as 5 cidades, ocorrências no mapa com balão, tempo e aviso, envio de equipe com chance de sucesso, reputação contra rivais, compra de policiais/veículos, melhorias da delegacia, abertura de cidades e salvamento.

**Architecture:** Lógica pura em classes GDScript `RefCounted` (`scripts/core/`), sem nós, testada em modo headless. Dados (cidades, ocorrências, unidades, preços) em JSON em `data/`. Um autoload `Game` liga a lógica às cenas. Cenas de UI e mapa (`scenes/`, `scripts/ui/`) só leem o estado e chamam métodos do `Game`. Arte desenhada por código (`_draw`) em estilo isométrico, trocável depois.

**Tech Stack:** Godot 4.7.2-stable (GDScript), exportação Android (APK debug), GitHub Actions.

**Spec:** `docs/design.md`

## Escopo deste plano

Este é o Plano 1 de 2. Fica para o **Plano 2**: patentes e escolha no Capitão, cansaço, cela/prisão, trotes e tutorial, ocorrência em cadeia, dia/noite, missões diárias, eventos, rostos e provocações dos rivais, central de despacho e renda offline, academia.

## Global Constraints

- Godot 4.7.2-stable. Download: `https://github.com/godotengine/godot/releases/download/4.7.2-stable/`
- Tela retrato: viewport 720×1280, `display/window/handheld/orientation = 1` (portrait), stretch mode `canvas_items`, aspect `expand`.
- Android: APK, package `com.comando190.jogo`, nome "Comando 190".
- Todo texto do jogo em português do Brasil.
- Nada copiado de jogo existente: nomes, arte e textos originais.
- Toda área tocável ≥ 88 px de altura (no viewport 720×1280).
- Valores de jogo (preços, recompensas, tempos) só nos JSON de `data/`, nunca fixos no código, exceto as regras da seção 5 e 6 do spec.
- Tempo para atender por tamanho: P 30 s, M 45 s, G 90 s, Gig 120 s.
- Perda de reputação ao ignorar: P −1, M −3, G −8, Gig −20. Ganho no sucesso: P +1, M +2, G +4, Gig +8. Falha: −metade da perda.
- Chance: acima do mínimo 100%; exatamente o mínimo 70%; faltando 1 unidade no total 50%; cada unidade a mais faltando −15%; piso 5%.
- Reputação limitada a 0–100. Multiplicador de recompensa = 0,8 + 0,7 × rep/100. Abaixo de 20: renda cai pela metade (multiplicador × 0,5). Nº 1 da cidade: × 1,2.
- Códigos de unidade: `P` patrulheiro, `T` tático, `N` negociador, `Pi` piloto, `M` moto, `V` viatura, `VR` viatura rápida, `B` blindado, `H` helicóptero, `A` avião.

## Review Focus

1. Unidade já em missão não pode ser enviada para outra ocorrência; a lista de envio só mostra livres.
2. Comprar sem dinheiro ou sem vaga: recusa com mensagem, dinheiro nunca fica negativo.
3. App fechado no meio de missões: ao reabrir, missões vencidas são resolvidas e unidades voltam livres (tempo salvo em horário Unix).
4. Ocorrência despachada não expira mais; ocorrência não despachada expira e conta como ignorada uma única vez.
5. Celulares com proporção diferente (ex.: 9:20, 3:4): nada some da tela; barra de cima e de baixo sempre visíveis.

---

## Estrutura de arquivos

```
project.godot
export_presets.cfg
icon.svg
data/cities.json          # 5 cidades: nome, rivais, custo, nível, paleta, locais
data/occurrences.json     # ocorrências: nome, tamanho, mínimo, recompensa, local, raridade por cidade
data/units.json           # tipos de unidade: nome, preço, velocidade, requisito
data/upgrades.json        # melhorias da delegacia: custos por nível, efeito
scripts/core/game_data.gd        # carrega JSON, consultas
scripts/core/dispatch_rules.gd   # chance de sucesso, duração da missão
scripts/core/reputation.gd       # reputação da cidade, divisão, multiplicador
scripts/core/progression.gd      # curva de nível
scripts/core/station.gd          # delegacia de uma cidade: unidades, melhorias, vagas
scripts/core/occurrence_spawner.gd
scripts/core/game_state.gd       # estado inteiro + regras de jogo
scripts/core/save_system.gd
scripts/autoload/game.gd         # autoload: GameState + relógio + sinais
scenes/main.tscn + scripts/ui/main.gd
scenes/city_map.tscn + scripts/ui/city_map.gd + scripts/ui/map_painter.gd
scenes/balloon.tscn + scripts/ui/balloon.gd
scenes/hud/top_bar.tscn, banner.tscn, bottom_nav.tscn (+ .gd)
scenes/panels/occurrence_panel.tscn, team_panel.tscn, fleet_panel.tscn, station_panel.tscn, cities_panel.tscn, ranking_panel.tscn (+ .gd)
tests/run_tests.gd               # executor de testes headless
tests/test_*.gd
tools/install_godot.sh
.github/workflows/android.yml
```

---

### Task 1: Projeto base e executor de testes

**Files:**
- Create: `project.godot`, `icon.svg`, `tools/install_godot.sh`, `tests/run_tests.gd`, `tests/test_smoke.gd`, `.gitignore`

**Interfaces:**
- Produces: comando de testes `godot --headless --path . --script res://tests/run_tests.gd` (sai com código 0 se tudo passar, 1 se falhar). Cada arquivo `tests/test_*.gd` estende `RefCounted`; métodos que começam com `test_` são executados; falha = chamar `fail(msg)` herdado de `res://tests/test_case.gd` com helpers `assert_eq(a, b, msg="")`, `assert_true(c, msg="")`, `assert_almost(a, b, eps=0.001, msg="")`.

- [ ] **Step 1:** `tools/install_godot.sh` baixa o editor Linux 4.7.2 para `~/.local/bin/godot` (e, com argumento `--templates`, instala os templates em `~/.local/share/godot/export_templates/4.7.2.stable/`). Rodar e conferir `godot --version` imprime `4.7.2.stable`.
- [ ] **Step 2:** Criar `project.godot` com nome "Comando 190", viewport 720×1280, retrato, stretch `canvas_items`/`expand`, renderer `gl_compatibility` (Android leve). `.gitignore` com `.godot/`, `*.apk`, `*.keystore`.
- [ ] **Step 3:** Escrever `tests/test_case.gd`, `tests/run_tests.gd` (varre `res://tests/test_*.gd`, imprime `PASS/FAIL nome`, total, `quit(code)`) e `tests/test_smoke.gd` com `test_falha_proposital` que chama `assert_eq(1, 2)`.
- [ ] **Step 4:** Rodar testes. Esperado: 1 FAIL, código de saída 1.
- [ ] **Step 5:** Trocar para `assert_eq(1, 1)`. Rodar. Esperado: `1 passed, 0 failed`, código 0.
- [ ] **Step 6:** Commit `Projeto base Godot e executor de testes`.

### Task 2: Dados do jogo

**Files:**
- Create: `data/cities.json`, `data/occurrences.json`, `data/units.json`, `data/upgrades.json`, `scripts/core/game_data.gd`
- Test: `tests/test_game_data.gd`

**Interfaces:**
- Produces: `class_name GameData extends RefCounted`
  - `static func load_default() -> GameData`
  - `cities: Array[Dictionary]` — cada uma `{id:int(1..5), name, rivals:Array[String], unlock_level:int, unlock_cost:int, palette:{ground,road,building,roof,accent}, locations:Array[{id:String, kind:String, name:String, x:float, y:float}]}`
  - `func occurrence(id: String) -> Dictionary` — `{id, name, size:"P"|"M"|"G"|"Gig", required:{code:int}, reward_money:int, reward_xp:int, location_kind:String, rarity:{"1":"comum",...}}` (chave de cidade como texto; ausente = não aparece)
  - `func occurrences_for_city(city_id: int) -> Array[Dictionary]` — inclui todas cuja `rarity` tem a cidade
  - `func unit(code: String) -> Dictionary` — `{code, name, kind:"police"|"vehicle", price:int, speed:float, requires_upgrade:String}` (`""` se nada)
  - `func upgrade(id: String) -> Dictionary` — `{id, name, max_level:int, costs:Array[int], effect_per_level:int}`

Conteúdo: todas as ocorrências e mínimos das tabelas da seção 4 do spec, com a regra "toda cidade tem as anteriores" expressa no campo `rarity` (ex.: `briga_bar` tem cidades 1–5). Cidade 4 repete `roubo_banco_pequeno` como incomum; cidade 5 repete `sequestro` como incomum. Desbloqueios da seção 3. Velocidades: M 1.3, V 1.0, VR 1.5, B 0.7, H 2.0, A 2.5. `H` requer `heliponto`, `A` requer `hangar`, `T` requer nível do chefe ≥ 10 (campo `requires_level`). Melhorias: `alojamento` (+4 vagas de policiais por nível, base 4), `garagem` (+2 vagas de veículo, base 2), `heliponto` (1 nível), `hangar` (1 nível). Cada cidade com locais para todos os `location_kind` das suas ocorrências, mais um local `delegacia`.

- [ ] **Step 1:** Testes:
  - `test_cinco_cidades`: `cities.size() == 5`; cidade 1 `rivals.size()==0`, cidade 2 `==1`, cidade 5 `==4`.
  - `test_cidades_herdam`: todo id de `occurrences_for_city(n)` também está em `occurrences_for_city(n+1)` para n=1..4.
  - `test_minimos_do_spec`: `roubo_supermercado.required == {"P":3,"V":3}`; `roubo_banco_grande.required == {"P":15,"T":5,"V":10,"B":2,"H":1}`; `fuga_aviao.size == "Gig"`.
  - `test_joalheria_comum_na_4`: `occurrence("assalto_joalheria").rarity["4"] == "comum"`.
  - `test_locais_existem`: para cada cidade, cada `location_kind` das suas ocorrências tem um local com esse `kind`.
- [ ] **Step 2:** Rodar. Esperado: FAIL (GameData não existe).
- [ ] **Step 3:** Escrever os JSON e `game_data.gd`.
- [ ] **Step 4:** Rodar. Esperado: PASS.
- [ ] **Step 5:** Commit `Dados de cidades, ocorrências, unidades e melhorias`.

### Task 3: Regras de envio

**Files:**
- Create: `scripts/core/dispatch_rules.gd`
- Test: `tests/test_dispatch_rules.gd`

**Interfaces:**
- Produces: `class_name DispatchRules`
  - `static func success_chance(required: Dictionary, sent: Dictionary) -> float`
  - `static func mission_seconds(size: String, sent: Dictionary, data: GameData) -> float` — base P 10, M 20, G 40, Gig 60, dividido pela menor `speed` entre os veículos enviados (sem veículo: ÷ 0.5)
  - `static func time_limit(size: String) -> float` — 30/45/90/120

Algoritmo de chance: `deficit = soma de max(0, req[c] - sent.get(c,0))`. Se `deficit == 0`: retorna 1.0 se `soma(sent) > soma(required)`, senão 0.7. Se `deficit > 0`: `max(0.05, 0.5 - 0.15 * (deficit - 1))`. Tipos enviados que a ocorrência não pede contam como extra.

- [ ] **Step 1:** Testes:
  - `test_minimo_exato`: `{"P":3,"V":3}` / mesmo → 0.7
  - `test_acima`: enviado `{"P":4,"V":3}` → 1.0
  - `test_falta_um`: `{"P":2,"V":3}` → 0.5
  - `test_falta_tres`: `{"P":1,"V":2}` → 0.2
  - `test_piso`: enviado `{}` para banco grande → 0.05
  - `test_tempo_limite`: P 30, Gig 120
  - `test_duracao_helicoptero`: `mission_seconds("G", {"P":6,"V":4,"H":1}, data)` == 40.0 (viatura 1.0 é a mais lenta)
- [ ] **Step 2:** Rodar → FAIL.
- [ ] **Step 3:** Implementar.
- [ ] **Step 4:** Rodar → PASS.
- [ ] **Step 5:** Commit `Regras de chance de sucesso e duração`.

### Task 4: Reputação e nível

**Files:**
- Create: `scripts/core/reputation.gd`, `scripts/core/progression.gd`
- Test: `tests/test_reputation.gd`, `tests/test_progression.gd`

**Interfaces:**
- Produces: `class_name CityReputation extends RefCounted`
  - `player: float` (inicial 50), `rivals: Dictionary` nome → float (inicial 50)
  - `func on_success(size: String) -> void`, `func on_failure(size: String) -> void`
  - `func on_ignored(size: String, rng: RandomNumberGenerator) -> String` — tira do jogador, sorteia rival ponderado por reputação, soma a ele, retorna o nome (`""` se não há rival)
  - `func player_share() -> float` — `player / (player + soma rivais)`; 1.0 sem rivais
  - `func reward_multiplier() -> float` — regra das Global Constraints (inclui ×0,5 abaixo de 20 e ×1,2 se nº 1)
  - `func ranking() -> Array` de `{name, rep, is_player}` ordenado desc
  - `func drift(seconds: float) -> void` — rivais somam 0,5 por minuto até 70
  - `func to_dict() -> Dictionary`, `static func from_dict(d) -> CityReputation`
- Produces: `class_name Progression` — `static func xp_to_next(level: int) -> int` = `round(100 * pow(level, 1.5))`

- [ ] **Step 1:** Testes: ignorar Gig tira 20 e o rival retornado sobe 20; limites 0 e 100; `player_share` com 50/50 → 0.5, sem rivais → 1.0; multiplicador rep 100 nº1 → 1.5×1.2 = 1.8; rep 10 → (0.8+0.07)×0.5 = 0.435; falha M tira 1.5; `drift(120)` leva rival de 50 a 51 e nunca passa de 70; `xp_to_next(1)==100`, `xp_to_next(4)==800`; ida e volta `to_dict/from_dict` igual.
- [ ] **Step 2:** Rodar → FAIL.
- [ ] **Step 3:** Implementar.
- [ ] **Step 4:** Rodar → PASS.
- [ ] **Step 5:** Commit `Reputação, rivais e curva de nível`.

### Task 5: Delegacia (unidades e melhorias)

**Files:**
- Create: `scripts/core/station.gd`
- Test: `tests/test_station.gd`

**Interfaces:**
- Produces: `class_name Station extends RefCounted`
  - `city_id: int`, `units: Array[Dictionary]` cada `{id:int, code:String, busy_until:int}` (Unix s; 0 = livre), `upgrades: Dictionary` id → nível
  - `func police_capacity(data) -> int`, `func vehicle_capacity(data) -> int`
  - `func can_buy(code: String, money: int, chief_level: int, data) -> String` — `""` se pode; senão motivo em português: `"Dinheiro insuficiente"`, `"Sem vaga no alojamento"`, `"Sem vaga na garagem"`, `"Precisa de Heliponto"`, `"Precisa de Hangar"`, `"Precisa do nível 10"`
  - `func add_unit(code: String) -> void`
  - `func free_counts(now: int) -> Dictionary` code → int
  - `func reserve(sent: Dictionary, until: int, now: int) -> bool` — marca unidades livres; falso e nada muda se faltar
  - `func release_due(now: int) -> void`
  - `func upgrade_cost(id, data) -> int` (-1 no máximo), `func apply_upgrade(id) -> void`
  - `to_dict / from_dict`

- [ ] **Step 1:** Testes: capacidade base 4/2 e alojamento nível 2 → 12; `can_buy("H")` sem heliponto → `"Precisa de Heliponto"`; sem dinheiro → `"Dinheiro insuficiente"`; 5º patrulheiro com alojamento 0 → `"Sem vaga no alojamento"`; `reserve({"P":2,"V":1})` com 2P 1V livres → true e `free_counts` zera; segunda reserva igual → false e nada muda; `release_due(until)` libera.
- [ ] **Step 2:** Rodar → FAIL.
- [ ] **Step 3:** Implementar.
- [ ] **Step 4:** Rodar → PASS.
- [ ] **Step 5:** Commit `Delegacia: unidades, vagas e melhorias`.

### Task 6: Gerador de ocorrências

**Files:**
- Create: `scripts/core/occurrence_spawner.gd`
- Test: `tests/test_spawner.gd`

**Interfaces:**
- Produces: `class_name OccurrenceSpawner`
  - `static func pick(city_id: int, data: GameData, rng: RandomNumberGenerator) -> Dictionary` — sorteia ocorrência da cidade por peso de raridade: comum 60, incomum 25, rara 4, muito_rara 1
  - `static func pick_location(city: Dictionary, kind: String, rng) -> Dictionary`
  - Constantes: `SPAWN_INTERVAL := 12.0` s por cidade aberta, `MAX_ACTIVE := 4` por cidade

- [ ] **Step 1:** Testes: com rng semeado, 10 000 sorteios na cidade 1 só retornam ids da cidade 1; na cidade 5, `roubo_banco_grande` sai entre 0,1% e 2% das vezes; `pick_location` retorna local com o `kind` pedido.
- [ ] **Step 2:** Rodar → FAIL.
- [ ] **Step 3:** Implementar.
- [ ] **Step 4:** Rodar → PASS.
- [ ] **Step 5:** Commit `Gerador de ocorrências por raridade`.

### Task 7: Estado do jogo

**Files:**
- Create: `scripts/core/game_state.gd`
- Test: `tests/test_game_state.gd`

**Interfaces:**
- Consumes: Tasks 2–6.
- Produces: `class_name GameState extends RefCounted`
  - Campos: `money:int` (inicial 1500), `xp:int`, `level:int` (1), `stations: Dictionary` city_id → Station, `reputations: Dictionary` city_id → CityReputation, `active: Array[Dictionary]` cada `{uid:int, occ_id, city_id, location:Dictionary, expires_at:float, dispatched:bool, sent:Dictionary, ends_at:float, chance:float}`, `log: Array[String]` (últimas 30 mensagens), `rng`
  - `func open_station(city_id: int) -> String` — `""` ou motivo; cidade 1 custa 500; demais `unlock_cost` + `unlock_level`; cria Station e CityReputation (rivais da cidade)
  - `func buy_unit(city_id, code) -> String`, `func buy_upgrade(city_id, upgrade_id) -> String`
  - `func dispatch(uid: int, sent: Dictionary, now: float) -> String` — reserva, calcula chance e `ends_at`; recusa se expirada ou já despachada
  - `func tick(now: float) -> Array[Dictionary]` — eventos para a UI: `{type:"spawned"|"expired"|"rival_took"|"success"|"failure"|"level_up", ...}`. Faz: liberar unidades, resolver missões vencidas (sorteio com `chance`; sucesso dá `reward_money × multiplicador` e `reward_xp`), expirar não despachadas (`on_ignored`), gerar novas por cidade a cada `SPAWN_INTERVAL` — sorteio `player_share`: se perder, gera evento `rival_took` sem ocorrência no mapa; drift dos rivais.
  - Sinal nenhum aqui (classe pura); o autoload transforma eventos em sinais.

- [ ] **Step 1:** Testes (rng semeado, `now` controlado):
  - `test_abrir_vila`: `open_station(1)` com 1500 → `""`, dinheiro 1000.
  - `test_cidade2_bloqueada`: nível 1 → motivo contém "nível 5".
  - `test_expira_uma_vez`: ocorrência ativa não despachada; `tick(expires_at+1)` gera 1 `expired`; `tick` seguinte não gera outro; reputação caiu exatamente a perda do tamanho.
  - `test_despachada_nao_expira`: despachar e `tick(expires_at+1)` antes do fim → sem `expired`.
  - `test_sucesso_paga`: chance 1.0 (envio acima do mínimo); após `ends_at` → evento `success`, dinheiro sobe `round(reward × multiplicador)`, unidades livres.
  - `test_unidade_ocupada`: despachar 1P em duas ocorrências com só 1P → segunda retorna motivo `"Equipe insuficiente livre"`… *(somente se `sent` exceder o livre; enviar menos que o mínimo é permitido)*.
  - `test_dinheiro_nunca_negativo`: comprar até recusar; `money >= 0`.
  - `test_sobe_nivel`: somar xp ≥ `xp_to_next(1)` gera `level_up` e `level == 2`.
- [ ] **Step 2:** Rodar → FAIL.
- [ ] **Step 3:** Implementar.
- [ ] **Step 4:** Rodar → PASS.
- [ ] **Step 5:** Commit `Estado do jogo: abrir cidades, despachar, resolver, expirar`.

### Task 8: Salvamento

**Files:**
- Create: `scripts/core/save_system.gd`
- Test: `tests/test_save.gd`

**Interfaces:**
- Produces: `class_name SaveSystem`
  - `static func to_dict(s: GameState) -> Dictionary`, `static func from_dict(d: Dictionary, data: GameData) -> GameState`
  - `static func save(s, path := "user://save.json") -> void`, `static func load_or_new(data, path := "user://save.json") -> GameState`
  - Tempos salvos em Unix (s). Ao carregar, chamar `tick(now)` para resolver o que venceu com o app fechado (o autoload faz isso).

- [ ] **Step 1:** Testes: ida e volta preserva dinheiro, nível, unidades ocupadas, reputações, ativas; arquivo corrompido → jogo novo sem travar; carregar estado com missão vencida e `tick(agora)` → unidades livres e `success`/`failure` gerado.
- [ ] **Step 2:** Rodar → FAIL.
- [ ] **Step 3:** Implementar.
- [ ] **Step 4:** Rodar → PASS.
- [ ] **Step 5:** Commit `Salvamento e retomada`.

### Task 9: Autoload e mapa da cidade

**Files:**
- Create: `scripts/autoload/game.gd` (registrar como `Game` em `project.godot`), `scenes/city_map.tscn`, `scripts/ui/city_map.gd`, `scripts/ui/map_painter.gd`, `scenes/balloon.tscn`, `scripts/ui/balloon.gd`, `scenes/main.tscn`, `scripts/ui/main.gd`
- Test: `tests/test_scenes_load.gd`

**Interfaces:**
- Produces (`Game`): `state: GameState`, `data: GameData`, `current_city: int`; sinais `state_changed`, `game_event(ev: Dictionary)`; `func now() -> float` (Unix); `_process` chama `state.tick` 4×/s e emite; salva a cada 10 s e em `NOTIFICATION_APPLICATION_PAUSED`/`WM_CLOSE_REQUEST`.
- Produces (`CityMap`): `func show_city(city_id: int)`, `func focus_occurrence(uid: int)` (tween da câmera 0,4 s), sinal `balloon_tapped(uid: int)`.
- `MapPainter.draw_city(canvas: CanvasItem, city: Dictionary)` desenha chão, ruas em grade isométrica e prédios (caixas com topo e duas faces em tons da `palette`), mais rótulo do local. Densidade e altura crescem com a cidade: vila 1 andar e ruas de terra; metrópole torres de 6–12 andares.
- Balão: ícone por tamanho, nome curto, barra de tempo que esvazia; vermelho pisca abaixo de 10 s; mostra "Em andamento" com barra de missão depois de despachada.
- Câmera arrastável com um dedo, limitada ao mapa; pinça para zoom 0,6–1,5.

- [ ] **Step 1:** Teste: instanciar `main.tscn`, `city_map.tscn`, `balloon.tscn` sem erro em headless.
- [ ] **Step 2:** Rodar → FAIL.
- [ ] **Step 3:** Implementar.
- [ ] **Step 4:** Rodar → PASS. Rodar o jogo com janela virtual (`godot --path . --headless --quit-after 300` sem erros no log) e tirar captura via `--write-movie` ou viewport `get_image()` em script de verificação; conferir visualmente a cidade 1 e a 5.
- [ ] **Step 5:** Commit `Mapa da cidade com balões e câmera`.

### Task 10: HUD e ficha da ocorrência

**Files:**
- Create: `scenes/hud/top_bar.tscn`, `scenes/hud/banner.tscn`, `scenes/hud/bottom_nav.tscn`, `scenes/panels/occurrence_panel.tscn` (+ scripts em `scripts/ui/`)
- Modify: `scenes/main.tscn`, `scripts/ui/main.gd`

**Interfaces:**
- Consumes: `Game`, `CityMap.focus_occurrence`, `balloon_tapped`.
- Barra de cima: dinheiro, nível com barra de XP, nome da cidade com ◀ ▶ (só cidades abertas), reputação.
- Faixa de aviso: desce do topo em `spawned`, `rival_took`, `success`, `failure`, `level_up`; fica 3 s; fila; tocar numa de `spawned` muda de cidade se preciso e chama `focus_occurrence`.
- Ficha: nome, local, tempo restante ao vivo, tabela "precisa / livre / enviar" por código com botões − e +, botão "Mínimo", chance em % com cor (verde 100, amarelo 70, laranja ≤50, vermelho ≤20), botão "Enviar" (mostra motivo se recusado).
- Barra de baixo: Equipe, Frota, Delegacia, Ranking, Cidades.
- Margens seguras: usar `DisplayServer.get_display_safe_area()` para afastar da câmera/entalhe.

- [ ] **Step 1:** Teste em `tests/test_scenes_load.gd`: ficha aberta com ocorrência de teste mostra chance "70%" ao tocar "Mínimo".
- [ ] **Step 2:** Rodar → FAIL.
- [ ] **Step 3:** Implementar.
- [ ] **Step 4:** Rodar → PASS. Capturas em 720×1280 e 720×1600 (Review Focus 5): barras visíveis nas duas.
- [ ] **Step 5:** Commit `HUD, avisos e ficha da ocorrência`.

### Task 11: Painéis de gestão

**Files:**
- Create: `scenes/panels/team_panel.tscn`, `fleet_panel.tscn`, `station_panel.tscn`, `cities_panel.tscn`, `ranking_panel.tscn` (+ scripts)

**Interfaces:**
- Consumes: `GameState.buy_unit`, `buy_upgrade`, `open_station`, `CityReputation.ranking`, `Station.free_counts`.
- Equipe/Frota: lista dos tipos com preço, quantos tem/livres, vagas usadas/total, botão Comprar (cinza com motivo quando `can_buy` recusa).
- Delegacia: cada melhoria com nível, efeito e custo do próximo.
- Cidades: 5 cartões; bloqueada mostra nível e custo; aberta mostra "Ir".
- Ranking: lista da cidade atual, jogador destacado.

- [ ] **Step 1:** Teste: abrir cada painel em headless; no painel Equipe com $0, botão de compra desativado e texto "Dinheiro insuficiente".
- [ ] **Step 2:** Rodar → FAIL.
- [ ] **Step 3:** Implementar.
- [ ] **Step 4:** Rodar → PASS. Partida curta automatizada (script que abre a vila, compra 2P 1V, despacha a 1ª ocorrência e avança o relógio) termina com dinheiro maior que antes da missão.
- [ ] **Step 5:** Commit `Painéis de equipe, frota, delegacia, cidades e ranking`.

### Task 12: APK no GitHub

**Files:**
- Create: `export_presets.cfg`, `.github/workflows/android.yml`, `README.md`

**Interfaces:**
- Preset "Android": APK, `package/unique_name=com.comando190.jogo`, `package/name="Comando 190"`, `screen/orientation=1`, arm64-v8a e armeabi-v7a, sem gradle build.
- Workflow em push para `main` e `claude/**`:
  1. `actions/setup-java` 17.
  2. `tools/install_godot.sh --templates`.
  3. Testes headless (falha → para).
  4. Configura SDK: editor settings `export/android/android_sdk_path=$ANDROID_HOME`.
  5. `keytool` gera keystore debug; exporta com `GODOT_ANDROID_KEYSTORE_DEBUG_PATH/USER/PASSWORD`.
  6. `godot --headless --export-debug "Android" build/comando-190.apk`.
  7. Upload do APK como artifact; em `main`, publica release `build-<run_number>` com o APK (`gh release create`, `permissions: contents: write`).
- README em português: como baixar e instalar no Android.

- [ ] **Step 1:** Push na branch; acompanhar o workflow com `gh run watch` (ou API).
- [ ] **Step 2:** Esperado: job verde, artifact `comando-190.apk` > 20 MB.
- [ ] **Step 3:** Corrigir falhas até verde.
- [ ] **Step 4:** Commit `Exportação Android e build no GitHub`.
