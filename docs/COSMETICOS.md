# Sistema de cosméticos

## Escopo da primeira versão

O sistema visual é global e vive na **Loja Oficial**, fora do Modo Carreira. Todo item adquirido ou equipado pode ser usado em partidas rápidas, modos especiais, História, treino, multiplayer e Carreira. O botão “Loja Oficial” da Carreira apenas abre a mesma loja e retorna ao hub ao sair.

Os 65 tacos atuais continuam sendo a coleção oficial, com seus próprios IDs, artes, compra e seleção — não foi criada uma segunda lista de skins. O catálogo existente já contém temas equivalentes às referências, como Quasar, Singularidade, Pulso Solar, Diamante Frio, Titan Pulse e Phoenix Gold. Os sets temáticos apontam diretamente para esses IDs (`cue_09`, `cue_05`, `cue_24` e `cue_28`) e consideram a posse no inventário original. Foram incluídas ainda as categorias de mesas, tecidos, bolas, efeitos de tacada, efeitos de colisão, efeitos de caçapa e trajetória. Avatares ficaram como extensão futura, pois não havia um ponto de renderização comum de jogador em todos os modos nesta versão.

## Arquitetura

- `data/cosmetic_data.gd`: catálogo central, raridades, preços, requisitos, conjuntos e padrões.
- `autoload/cosmetic_manager.gd`: inventário, compra, desbloqueio, equipar, qualidade e loadout global.
- `ui/cosmetic_preview.gd`: preview 2D isolado, sem física, IA ou mesa jogável.
- `gameplay/visual/cosmetic_effect_pool.gd`: pool fixo e reutilizável de efeitos por evento.
- `gameplay/physics/pool_simulation.gd`: somente leitura dos parâmetros visuais e desenho procedimental.
- `network/pool_state_codec.gd`: sincronização compacta do ID do taco cosmético durante a preparação da tacada.

O taco original continua sendo responsável por `power`, `aim`, `spin`, `control` e também por sua própria aparência. Na Carreira, a neutralização física já existente continua sendo aplicada depois do carregamento visual: o taco selecionado permanece visível, sem vantagem comprada.

## Persistência e migração

O save foi elevado à versão 10 e ganhou a chave `cosmetics`, com IDs adquiridos, um ID equipado por slot, ativação de efeitos, qualidade e conjuntos completos. Saves anteriores recebem os itens padrão de forma aditiva, sem perder tacos, moedas, progresso, História, torneio ou Carreira.

## Android e desempenho

Os efeitos são acionados somente por eventos e usam no máximo 20 entradas pré-alocadas. Não há criação e destruição de Nodes durante a partida. A qualidade cosmética oferece `LOW`, `MEDIUM`, `HIGH` e `ULTRA`; em Android com seleção automática usa `LOW`. Em baixa qualidade, emissão de bolas é desligada e cada evento usa apenas duas partículas procedimentais. O renderer não realiza buscas recorrentes na `SceneTree`.

## Multiplayer

Somente o ID curto do taco cosmético é anexado ao pacote de pose. Ele é enviado ao iniciar a preparação ou quando muda, não em todos os pacotes intermediários. Equipamento e física continuam autoritativos no host e usam o ID de equipamento já existente.

## Testes

Execute:

```powershell
& Godot --headless --path . --script res://tests/run_cosmetic_tests.gd
& Godot --headless --path . --script res://tests/run_network_smoke.gd
```

Os testes cobrem integridade do catálogo, slots padrão, conjuntos, reutilização do pool, compra/equipamento, neutralidade física, tamanho/round-trip do pacote por ID e integração com a Loja Oficial.

## Pendências possíveis

- avatares, quando houver uma apresentação de perfil comum a todos os modos;
- recompensas sazonais e eventos temporários conectados ao catálogo;
- telemetria de custo por efeito em aparelhos Android reais para ajustar automaticamente o teto de qualidade.
