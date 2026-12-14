# Comando 190 — Plano 3: sistemas da Parte 2

Base: `docs/design.md` (seções de Parte 2). Lógica em classes puras com testes; interface depois.

## Regras escolhidas (números ajustáveis)

**Patentes.** Cada policial guarda `missions`. 3 → Sargento, 8 → Tenente, 15 → Capitão.
Cada patente acima de soldado dá +3% de chance na ocorrência (por policial enviado, teto 100%).
Ao virar Capitão, um Patrulheiro gera uma escolha: "ir para a Força Tática" (vira `T`) ou
"ficar na patrulha" (+5% extra por ser capitão). Escolha pendente fica salva até o jogador decidir.

**Cansaço.** Cada missão soma cansaço aos policiais enviados: P 10, M 20, G 30, Gig 40 (teto 100).
Policial livre descansa `0,4/s + 0,2/s por nível de alojamento`. Com cansaço ≥ 70 está "cansado":
se algum policial cansado for na missão, ela demora 30% a mais. Com 100 está "exausto" e não
pode ser enviado. O envio escolhe os policiais menos cansados primeiro.

**Cela e prisão.** Ocorrência resolvida gera presos: P 0–1, M 1, G 2, Gig 3. Cela da delegacia:
4 vagas + 2 por nível de Carceragem (melhoria nova). Cela cheia: o pagamento cai 30%.
Presídio (opcional, um só, global): níveis 1–3. Nível 1 aceita presos de P e M, nível 2 também G,
nível 3 também Gig. A cada 30 s transfere presos aceitos das celas e paga por preso
($ 60 / 150 / 400 / 1200 e XP 2 / 5 / 12 / 30 por tamanho). Capacidade 20 × nível; cada preso
cumpre 3 min e sai.

**Trotes.** Chance de trote por cidade: 8%, 10%, 12%, 14%, 16%. Toda ocorrência traz o texto
da ligação 190. Trotes têm uma pista; na Vila a pista é óbvia, na Metrópole é sutil, e ligações
reais às vezes trazem detalhe estranho (a partir da cidade 3). Botão "É trote": acertou dá
$ e XP; errou conta como ocorrência ignorada. Mandar equipe para trote: a equipe volta sem nada
e perde 1 de reputação. Trote ignorado não tira reputação.

**Cadeia.** Algumas ocorrências, ao terminar com sucesso, podem gerar outra na hora
(ex.: roubo a supermercado → perseguição 30%; perseguição → acidente 25%). Ficam em
`occurrences.json` no campo `chain`.

**Dia e noite.** Ciclo de 10 min reais (6 dia, 4 noite). À noite: ocorrências 30% mais frequentes
e brigas/assaltos com peso 1,5×. Mapa escurece e postes acendem.

**Missões diárias.** 3 por dia (data local), sorteadas de modelos: resolver N ocorrências, ganhar
$ N, atender N brigas, descobrir N trotes, comprar 1 unidade. Recompensa $ + XP ao tocar "Pegar".

**Eventos.** A cada 5 min, 25% de chance de evento numa cidade com delegacia: Carnaval, Jogo de
futebol, Show na praça. Duram 2 min: ocorrências 2× mais frequentes, pesos extras em tipos ligados
ao evento e recompensa 1,5×.

**Rivais com cara.** Cada chefe rival tem rosto gerado (pele, cabelo, bigode, quepe) e frases de
provocação quando passa você no ranking, e frases de derrota quando você passa ele.

**Central de despacho.** Melhoria nova (3 níveis). Atende sozinha ocorrências P (nível 1),
até M (nível 2), até G (nível 3) com 70% do pagamento, se houver equipe mínima livre.
Renda offline: com o app fechado, ganha por minuto `nível × 20% do pagamento médio das
ocorrências P da cidade`, até 8 h. Ao voltar aparece "Enquanto você estava fora: +$X".

**Academia.** Melhoria nova (1 nível): necessária para contratar Força Tática.

**Tutorial.** Passos na primeira vez: abrir delegacia, tocar no balão, ler a ligação, enviar,
como reconhecer trote, comprar unidades. Pode pular. Passo atual fica salvo.

## Tarefas
1. Dados: `chain`, `arrests` por tamanho, melhorias novas, `data/calls.json`, `data/rivals.json`.
2. Station: patentes, cansaço, cela, escolha de capitão. Testes.
3. Prison, DayCycle, Events, DailyMissions, Calls (trotes). Testes.
4. GameState integra tudo + central + offline. SaveSystem versão 2 (lê versão 1). Testes.
5. Interface: ficha com ligação e "É trote", Equipe com patente/cansaço, painel Missões,
   Presídio no painel Base, rostos no Ranking, escolha de capitão, noite no mapa, tutorial.
6. CI verde e APK.
