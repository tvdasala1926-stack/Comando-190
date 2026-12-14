# Comando 190 — Design: visual e som (adendo)

Data: 2026-12-14. Complementa `docs/design.md`.

## Por quê
Primeiro teste no celular: jogo funciona, mas "tudo feio, quadrado, sem som". Objetivo: aparência de jogo de verdade e sons/música.

## Decidido com o usuário
- Arte do pacote Kenney (CC0, uso comercial liberado): cidade isométrica, prédios modulares, terreno, veículos (viatura em 8 direções), botões arredondados, ícones.
- Botões e menus arredondados, com ícones e animação.
- Sons: cliques, dinheiro, sucesso/falha, nível, sirene, buzina, motor, briga (socos e gritaria), música de fundo. Liga/desliga som e música.
- Ordem: visual + som primeiro; sistemas da Parte 2 depois.

## Decisões do Claude
- Fonte Fredoka (Google Fonts, licença OFL): arredondada, boa leitura.
- Vila Esperança usa o pacote de terreno (grama, terra, estrada com grama); cidades 2–5 usam calçada e asfalto. Altura dos prédios cresce por cidade (vila 1 andar com telhado, metrópole 6–12 andares).
- Prédios montados por peças: térreo + andares + telhado/terraço.
- Viaturas andam pelas ruas (caminho pela grade), com sprite certo para cada direção. Carros civis circulando para dar vida.
- Sons do Kenney quando existem; sirene, buzina, motor, multidão e música gerados por código (originais).
- Créditos em `CREDITS.md`.

## Fora de escopo
Personagens animados a pé, 3D real, dublagem.
