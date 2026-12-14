# Comando 190 — Plano 2: Visual e som

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use checkbox syntax.

**Goal:** Trocar a arte desenhada por código pela arte Kenney, refazer a interface (arredondada, fonte nova, ícones, animações) e adicionar sons e música.

**Architecture:** `CityLayout` (classe pura) decide o que vai em cada tile; `MapPainter` só desenha texturas a partir do layout. `RoadPath` (pura) calcula o caminho das viaturas pela grade de ruas. Autoload `Sfx` toca efeitos e música, com preferências em `user://settings.json`. Tema da interface montado em `UiKit`.

**Tech Stack:** Godot 4.7.2, PNG/OGG do Kenney (CC0), fonte Fredoka (OFL), áudio gerado com Python+numpy+ffmpeg.

**Spec:** `docs/design-visual-som.md` (+ `docs/design.md`)

## Global Constraints
- Grade isométrica: tile 132×66 px (`MapPainter.TILE_W=132`, `TILE_H=66`); ruas em `x%4==0 or y%4==0`.
- Tiles de chão: ancorar pelo fundo-centro em `tile_center + (0, 68)`.
- Prédios: térreo ancorado como tile; andar `k` (1..n) desenhado em `(térreo.x+17, térreo.y-35*k)`.
- Todo asset usado fica em `assets/` com licença ao lado; nada baixado em tempo de execução.
- Toque ≥ 88 px; texto em pt-BR; sem copiar jogo existente.

## Review Focus
1. Viatura nunca anda por cima de prédio: todos os pontos do caminho estão em tiles de rua.
2. Som desligado continua desligado depois de fechar e abrir o app.
3. Muitos sons ao mesmo tempo (várias ocorrências) não estouram: limite de vozes.
4. Celular fraco: mapa desenhado uma vez (cache), não a cada quadro.
5. Texto longo (nomes de locais/ocorrências) não sai do botão/balão.

---

### Task 1: Importar assets e créditos
Files: `assets/**`, `CREDITS.md`, `tools/import_assets.py`, Test `tests/test_assets.gd`
- [ ] Teste: `test_assets_existem` — cada caminho em `AssetCatalog.ALL` carrega como `Texture2D`/`AudioStream`/`FontFile`.
- [ ] Rodar → FAIL. Script copia só os arquivos usados (tiles de cidade e terreno, peças de prédio, viatura e 4 carros civis em 8 direções, detalhes, botões/painéis do UI pack, ~20 ícones, áudios) e licenças. `AssetCatalog` com constantes de caminho.
- [ ] Rodar → PASS. Commit.

### Task 2: Layout da cidade
Files: `scripts/core/city_layout.gd`, Test `tests/test_city_layout.gd`
- Interface: `CityLayout.build(city: Dictionary) -> Dictionary` → `{size, cells: {Vector2i: {ground: String, building: {base: String, floors: Array[String], roof: String} ou {}, prop: String}}}` (strings = caminhos de textura).
- [ ] Testes: rua X/Y/cruzamento com o tile certo; local tem prédio; delegacia tem peça de delegacia; vila usa terreno e telhado; andares por cidade dentro de `floors`; determinístico (mesma cidade → mesmo layout).
- [ ] FAIL → implementar → PASS → commit.

### Task 3: Desenhar o mapa com texturas
Files: `scripts/ui/map_painter.gd`, `scripts/ui/city_map.gd`
- [ ] Teste: `MapPainter.draw_city` não falha em nenhuma das 5 cidades (headless, CanvasItem fora da tela).
- [ ] Implementar ordem de desenho por `x+y`; rótulos em "pílula" arredondada com fonte nova; ícone de distintivo na delegacia.
- [ ] Capturas das 5 cidades; conferir.
- [ ] Commit.

### Task 4: Viaturas e trânsito
Files: `scripts/core/road_path.gd`, `scripts/ui/vehicle_layer.gd`, Test `tests/test_road_path.gd`
- Interface: `RoadPath.route(from: Vector2i, to: Vector2i, size: int) -> Array[Vector2i]` (tiles de rua, do acesso da origem ao acesso do destino); `RoadPath.dir8(a: Vector2, b: Vector2) -> String` ("N","NE",…).
- [ ] Testes: todos os pontos são rua; começa vizinho à origem; termina vizinho ao destino; `dir8` certo para 4 casos.
- [ ] Viatura: ida, espera no local com giroflex, volta; carros civis rodando em laço.
- [ ] Commit.

### Task 5: Interface nova
Files: `scripts/ui/ui_kit.gd`, HUD e painéis, `assets/fonts/Fredoka.ttf`
- [ ] Teste: `UiKit.button` usa `StyleBoxTexture` e fonte Fredoka; `UiKit.icon_button` tem ícone.
- [ ] Tema: botões 9-slice do UI pack (verde/amarelo/azul/vermelho), painéis com sombra e cantos 28 px, barra de baixo com ícones, barra de cima com moeda/estrela/escudo, animação de toque (escala 0,92 → 1), balões arredondados.
- [ ] Capturas e conferência; commit.

### Task 6: Sons e música
Files: `tools/gen_audio.py`, `assets/audio/**`, `scripts/autoload/sfx.gd`, `scripts/core/settings.gd`, `scripts/ui/settings_panel.gd`, Test `tests/test_settings.gd`
- Interface: `Sfx.play(name: String)`, `Sfx.music(on: bool)`, `Settings.load/save`, `Settings.music_on`, `Settings.sfx_on`.
- [ ] Testes: settings ida e volta; `Sfx.play("nao_existe")` não trava; limite de 8 vozes.
- [ ] Gerar: sirene, buzina, motor (loop), multidão (loop), música (loop ~60 s). Ligar: clique, compra (moedas), sucesso, falha, nível, nova ocorrência (rádio), envio (sirene), briga (socos + multidão quando briga visível).
- [ ] Botão de engrenagem → painel com Som e Música.
- [ ] Commit.

### Task 7: Build
- [ ] Push; workflow verde; APK publicado.
