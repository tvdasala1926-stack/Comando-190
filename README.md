# Comando 190

Jogo de polícia para celular Android (em pé). Você é o chefe de polícia: abre delegacias, atende ocorrências no mapa, monta sua equipe e disputa reputação com delegacias rivais em 5 cidades.

## O que tem no jogo

- 8 cidades, da vila de interior à Capital Federal (com Porto Azul e Fronteira Sul), com arte isométrica, trânsito e viaturas nas ruas.
- 30+ tipos de ocorrência com tempo para atender, ligação 190 e trotes com pistas.
- Policiais com patente (Soldado → Capitão) e cansaço; capitão escolhe Força Tática ou patrulha.
- Cela, presídio opcional, central de despacho com renda offline.
- Dia e noite, eventos (Carnaval, futebol, show), missões diárias e rivais com rosto e provocações.
- Unidade K9 com canil: barrinha passiva que acha droga, armas ou um depósito do tráfico.
- Minijogos às vezes: prisão em flagrante e perseguição arrastando o dedo.
- Pintura das viaturas e uniformes; chuva; operação especial da semana com várias cidades.
- Notificações no celular quando a equipe volta ou a central rende.
- Sons e música originais; liga/desliga em Ajustes.

## Como instalar no celular

1. No celular, abra a página **Releases** deste repositório:
   `https://github.com/tvdasala1926-stack/Comando-190/releases`
2. Toque na versão mais nova e depois em **comando-190.apk** para baixar.
3. Abra o arquivo baixado. Se o Android pedir, permita **"Instalar apps desconhecidos"** para o navegador.
4. Toque em **Instalar** e depois em **Abrir**.

## Para quem desenvolve

- Engine: Godot 4.7.2 (`tools/install_godot.sh`)
- Testes: `tools/test.sh`
- Arte: `python3 tools/import_assets.py <kenney.nl> <fontes>`; sons: `python3 tools/gen_audio.py`
- Design: `docs/design.md`
- O APK é gerado automaticamente pelo GitHub Actions a cada envio.
