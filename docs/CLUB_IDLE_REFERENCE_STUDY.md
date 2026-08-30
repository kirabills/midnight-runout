# Estudo de referência — clube físico em jogos idle/tycoon

## Objetivo

Transformar o Clube do Modo Carreira em um espaço físico profissional e legível no Android. As referências abaixo são usadas para entender composição, hierarquia e comunicação de sistemas; nenhuma arte externa será copiada ou incorporada ao projeto.

## Referências pesquisadas

- Hotel Empire Tycoon — Codigames: https://codigames.com/game/hotel-empire-tycoon/
- Hotel Empire Tycoon — Google Play: https://play.google.com/store/apps/details?id=com.codigames.hotel.empire.tycoon.idle.game
- Idle Theme Park Tycoon — Google Play: https://play.google.com/store/apps/details?id=com.codigames.idle.theme.park.tycoon
- Prison Empire Tycoon — Google Play: https://play.google.com/store/apps/details?id=com.codigames.idle.prison.empire.manager.tycoon
- Idle Supermarket Tycoon — Google Play: https://play.google.com/store/apps/details?id=com.codigames.market.idle.tycoon
- Skylanders: Lost Islands — estudo de UI/UX de Steve Moss: https://www.moss.media/skylanders-lost-islands
- Town Builder: Idle Empire — estudo de produção modular: https://www.behance.net/gallery/228073571/Town-Builder-Idle-Empire

## Estrutura física observada

### 1. Um diorama contínuo

Os setores pertencem ao mesmo prédio, compartilham piso, paredes, corredores, fachada e circulação. A câmera mostra o suficiente para entender o negócio inteiro sem transformar cada instalação em uma miniatura desconectada.

### 2. Módulos com função visual imediata

Cada área possui uma silhueta e props próprios. Recepção tem balcão e fila; bar tem estoque e assentos; loja tem expositores; área principal tem os equipamentos que geram a atividade central.

### 3. Crescimento visível no espaço

Upgrades não alteram apenas números. Eles aumentam densidade, capacidade, acabamento, iluminação, ocupação e qualidade dos equipamentos. O jogador consegue comparar visualmente um negócio modesto com um negócio desenvolvido.

### 4. Operação legível

Poucos personagens e marcadores de estado mostram demanda, atendimento, produção e problemas. O movimento é curto e previsível, ligado aos pontos de serviço. Não é necessário simular navegação complexa para comunicar vida.

### 5. Interface subordinada ao prédio

Indicadores principais ficam nas bordas e ações detalhadas aparecem após o toque. O cenário permanece como elemento dominante. Avaliações recentes do Hotel Empire Tycoon também mostram que excesso de ícones laterais prejudica a área disponível para tocar no prédio.

## Aplicação no Midnight Runout

- Perspectiva 2.5D consistente, em um único prédio recortado.
- Paleta própria: carvão, madeira de nogueira, verde de mesa, latão e luz quente.
- Salão principal como maior módulo visual.
- Bar, loja e recepção conectados por piso e circulação.
- Placas físicas e marcadores pequenos, sem botões sobre o cenário.
- Seleção por `Area2D`, com contorno dedicado em vez de clarear o módulo inteiro.
- Atores leves movidos por `Tween`, sem `_process()` e sem física de corpos.
- Estado e aparência reconstruídos a partir do save.
- Evolução por níveis representada com props persistentes em `Level2Details` a `Level5Details`.

## Restrições técnicas

- Nenhuma imagem única representando o clube inteiro.
- Nenhum `Button` dentro do mundo físico.
- Nenhum custo recorrente de layout ou busca na `SceneTree` por frame.
- Quantidade pequena e fixa de atores e efeitos.
- Touch preservado por polígonos de colisão maiores que os objetos visuais.
