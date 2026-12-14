# Comando 190 — Documento de Design

Data: 2026-12-14
Plataforma: Android (APK), celular em pé (retrato)
Engine: Godot 4, 2D com visual 2.5D (isométrico)

## 1. Ideia e porquê

Jogo de gestão de polícia para celular. O jogador é o chefe de polícia: começa numa vila sem delegacia, abre a sua, atende ocorrências no mapa, monta a força policial e expande para cidades maiores, disputando reputação com delegacias rivais.

Inspirado em anúncios de jogos "idle de polícia" que prometem algo que o jogo real não entrega. Aqui o objetivo é entregar de verdade: mapa vivo com ocorrências, força mínima por ocorrência, concorrência e progressão por cidades.

Tudo é original: nome, personagens, arte e textos. Nada copiado de jogo existente.

## 2. Objetivos, fora de escopo, anti-objetivos

**Objetivos (v1)**
- 5 cidades jogáveis, cada uma com visual próprio.
- Ocorrências no mapa com balão, tempo e aviso no topo.
- Força mínima, chance de sucesso, reputação e rivais.
- Delegacia, prisão opcional, patentes, cansaço, dia/noite, missões diárias, eventos, trotes.
- Salvar progresso e ganhar com o app fechado (central de despacho).
- APK instalável, gerado no GitHub.

**Fora de escopo (v1)**
- Dinheiro real, anúncios, online, ranking global, mais de 5 cidades, iPhone.

**Anti-objetivos (seria fracasso mesmo funcionando)**
- Virar só "clicar e esperar número subir" sem decisão.
- Ocorrência grande impossível de atender por falta de aviso claro do que falta.
- Telas pequenas demais para tocar com o dedo.

## 3. Cidades

| # | Cidade | Rivais | Desbloqueio | Visual |
|---|---|---|---|---|
| 1 | Vila Esperança | 0 | início | interior, ruas de terra, casas simples, sujinho |
| 2 | São Bento | 1 | Nv 5 + $10 mil | cidade pequena, praça, igreja, comércio de rua |
| 3 | Porto Novo | 2 | Nv 12 + $100 mil | prédios baixos, avenida, posto |
| 4 | Nova Capital | 3 | Nv 22 + $1 mi | prédios altos, trânsito, shopping |
| 5 | Metrópole | 4 | Nv 35 + $10 mi | arranha-céus, porto, aeroporto, presídio |

Regra: toda cidade tem as ocorrências das anteriores, mais as próprias. A raridade pode mudar por cidade.

Cada cidade tem mapa fixo com locais nomeados (bar, mercado, banco, joalheria, posto, porto, presídio, aeroporto...). As ocorrências nascem nesses locais.

## 4. Ocorrências

Legenda: P patrulheiro, T força tática, N negociador, Pi piloto, M moto, V viatura, VR viatura rápida, B blindado, H helicóptero, A avião.

Raridade: Comum (toda hora), Incomum (algumas por dia), Rara (1–2 por dia), Muito rara (evento).

Tamanho define tempo para atender e perda de reputação se ignorar:

| Tamanho | Tempo | Reputação perdida |
|---|---|---|
| Pequena | 30 s | −1 |
| Média | 45 s | −3 |
| Grande | 90 s | −8 |
| Gigante | 120 s | −20 |

### Cidade 1
| Ocorrência | Mínimo | Tam. | Raridade |
|---|---|---|---|
| Carro mal estacionado | 1P 1V | P | Comum |
| Som alto | 1P 1V | P | Comum |
| Briga de bar | 2P 1V | P | Comum |
| Briga de rua | 2P 1V | P | Comum |
| Furto de bicicleta | 1P 1M | P | Incomum |
| Animal solto na pista | 1P 1V | P | Incomum |

### Cidade 2 (+ anteriores)
| Ocorrência | Mínimo | Tam. | Raridade |
|---|---|---|---|
| Acidente de trânsito | 2P 2V | M | Comum |
| Vandalismo | 2P 1V | P | Comum |
| Furto de carro | 2P 2V | M | Comum |
| Roubo a supermercado | 3P 3V | M | Incomum |
| Roubo a farmácia | 3P 2V | M | Incomum |

### Cidade 3 (+ anteriores)
| Ocorrência | Mínimo | Tam. | Raridade |
|---|---|---|---|
| Assalto a posto | 4P 3V | M | Comum |
| Perseguição | 2P 2VR | M | Incomum |
| Briga de torcida | 8P 4V | G | Incomum |
| Roubo a loja de celular | 4P 3V | M | Incomum |
| Roubo a banco pequeno | 6P 2T 5V | G | Rara |

### Cidade 4 (+ anteriores)
| Ocorrência | Mínimo | Tam. | Raridade |
|---|---|---|---|
| Assalto a joalheria | 6P 2T 4V | G | Comum |
| Roubo a banco pequeno | 6P 2T 5V | G | Incomum |
| Roubo a carro-forte | 4P 4T 4V 2B | G | Incomum |
| Desmanche de carros | 6P 4V 1H | G | Incomum |
| Sequestro | 4P 4T 1N 4V 1H | Gig | Rara |

### Cidade 5 (+ anteriores)
| Ocorrência | Mínimo | Tam. | Raridade |
|---|---|---|---|
| Sequestro | 4P 4T 1N 4V 1H | Gig | Incomum |
| Tráfico no porto | 8P 4T 4V 1H | G | Incomum |
| Rebelião em presídio | 20P 8T 4B | Gig | Rara |
| Roubo a banco grande | 15P 5T 10V 2B 1H | Gig | Muito rara |
| Fuga de avião | 4T 1Pi 1A 1H | Gig | Muito rara |

Todos os números são iniciais e serão balanceados em teste.

### Ocorrência em cadeia
Algumas, ao terminar, abrem outra ligada: perseguição → acidente; roubo a banco → perseguição; sequestro → negociação com tempo extra. Probabilidade por tipo (ex.: 25%).

### Trotes (chamada 190 falsa)
- Parte das ocorrências é trote. Trote atendido: equipe perde tempo, sem recompensa.
- Trote ignorado: sem perda de reputação.
- Cada ocorrência mostra uma ficha da chamada (quem ligou, descrição, local). Trotes têm pistas: local que não existe, descrição contraditória, horário estranho, ligação repetida do mesmo número.
- Cidade 1: pistas óbvias. Metrópole: pistas sutis, mais de uma pista exigida para ter certeza.
- Tutorial ensina a reconhecer.

## 5. Fluxo de uma ocorrência

1. Ocorrência nasce num local do mapa: balão em cima do prédio com ícone e contador.
2. Faixa de aviso desce no topo da tela: "🚨 Assalto no Banco Central!".
3. Tocar no aviso leva a câmera até o balão.
4. Tocar no balão abre a ficha: descrição, força mínima, tempo, pistas de trote.
5. Jogador escolhe quem e o que mandar (atalho "mandar mínimo").
6. Chance de sucesso mostrada antes de enviar:
   - acima do mínimo: 100%
   - exatamente o mínimo: 90%
   - um pouco abaixo (até 1 unidade faltando por tipo): 75%
   - cada unidade a mais faltando: −15%, mínimo 10%
7. Equipe vai até o local (tempo depende do veículo mais lento), resolve e volta.
8. Sucesso: dinheiro, experiência, reputação, presos. Falha: sem recompensa, −metade da perda de reputação.
9. Tempo acabou sem envio: conta como ignorada.

## 6. Reputação e rivais

- Cada delegacia (sua e rival) tem reputação 0–100 em sua cidade.
- Ignorar: você perde pelo tamanho; a rival atende no seu lugar e ganha o mesmo valor. Aviso: "Delegacia X atendeu o roubo a banco".
- Atender com sucesso: +1 (P), +2 (M), +4 (G), +8 (Gig).
- Divisão das ocorrências: sua fatia = sua reputação / soma das reputações da cidade.
- Reputação alta paga mais (multiplicador 0,8x a 1,5x).
- Abaixo de 20: prefeitura corta verba, renda passiva cai pela metade.
- Ser nº 1 da cidade: bônus permanente de +20% no dinheiro daquela cidade.
- Cidade 1 não tem rival: ignorar só tira reputação.
- Rivais têm chefe com nome e retrato original, e mandam provocações curtas quando você passa ou cai no ranking.
- Rivais evoluem devagar sozinhos, para não ficarem parados.
- Tela de ranking por cidade.

## 7. Força policial

### Policiais e patentes
Patentes: Soldado → Sargento → Tenente → Capitão. Sobe com experiência de ocorrências atendidas.
- Patente maior: mais eficiência (conta como mais força) e descansa melhor.
- Ao chegar a Capitão, o jogador escolhe: vai para a Força Tática ou continua Capitão na força normal (líder de patrulha, bônus para a equipe).
- Tipos: Patrulheiro, Força Tática, Negociador, Piloto.

### Cansaço
- Cada atendimento cansa. Cansado = mais lento; exausto = indisponível.
- Descansa na delegacia. Alojamento melhor = descanso mais rápido.

### Veículos
Moto, Viatura, Viatura rápida, Blindado, Helicóptero, Avião. Melhorias: velocidade e capacidade.

## 8. Delegacia (uma por cidade)
Melhorias: Alojamento (vagas e descanso), Garagem (vagas), Academia (treino tático), Heliponto (helicóptero), Hangar (avião), Central de despacho (atende sozinha ocorrências pequenas; gera renda com o app fechado), Carceragem (vagas de cela).

## 9. Prisão (opcional)
- Presos de ocorrências resolvidas vão para a cela da delegacia. Cela cheia impede ocorrências que geram presos até liberar.
- O jogador pode abrir uma Prisão (opcional). Ela recebe presos, gera dinheiro e experiência por preso.
- Níveis de prisão: nível baixo aceita só presos de crimes pequenos; melhorias liberam presos de crimes maiores (que pagam mais).

## 10. Sistemas de tempo
- **Dia e noite:** ciclo de alguns minutos reais. À noite: mais brigas e assaltos.
- **Missões diárias:** 3 por dia (ex.: "resolva 5 brigas"). Recompensa extra.
- **Eventos:** Carnaval, jogo de futebol, show. Onda de ocorrências por tempo limitado.
- **Renda offline:** central de despacho produz enquanto o app está fechado (limite de horas).

## 11. Progressão
Dinheiro (comprar e melhorar), experiência (nível do chefe), nível (libera cidades, veículos, tipos de policial), reputação (domínio da cidade).

## 12. Telas
- Mapa da cidade (principal), com barra superior (dinheiro, nível, cidade, reputação) e faixa de aviso.
- Ficha da ocorrência (envio de equipe, chance, pistas).
- Equipe, Frota, Delegacia, Prisão, Ranking, Cidades, Missões.
- Tutorial no início: atender, força mínima, chance, reputação, trote.

Layout retrato:
```
┌───────────────────────┐
│ $ 12.500   ⭐ Nv 8     │
│ São Bento  ◀ ▶  Rep 72 │
│ 🚨 Assalto no Banco!   │
├───────────────────────┤
│     mapa da cidade    │
│   ⚠️ roubo  ⚠️ briga   │
│      🚓→   🏢          │
├───────────────────────┤
│ 👮Equipe 🚓Frota 🏢Base │
│ 🏆Ranking  🗺️Cidades   │
└───────────────────────┘
```

## 13. Abordagens consideradas
| Opção | Prós | Contras |
|---|---|---|
| **Godot 4 (escolhida)** | grátis, leve, bom em 2D/2.5D, APK pequeno | menos tutoriais |
| Unity | popular | pesada, APK grande, não roda neste ambiente |
| Flutter + Flame | bom para apps | fraco para mapa animado com muita coisa |

Escolha do Claude, aceita pelo usuário.

## 14. Restrições técnicas
- Ferramentas Android não baixam neste ambiente; o APK é gerado por GitHub Actions no repositório `comando-190` e baixado de lá.
- Sem artista nem gerador de imagens: v1 usa arte simples feita por código (formas, cores, sombras isométricas). Arte organizada para troca posterior sem mexer na lógica.
- Dados de ocorrências, cidades, veículos e preços em arquivos de dados, para balancear sem mexer no código.

## 15. Deixado para quem constrói
Valores de economia (preços, recompensas, curva de nível), duração do ciclo dia/noite, quantidade de ocorrências simultâneas, nomes dos locais e dos chefes rivais, layout exato dos mapas.
