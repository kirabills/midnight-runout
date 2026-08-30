# Auditoria do Modo Clube — migração para ambiente físico em Nodes

Data da auditoria: 29/08/2026.

## Escopo e decisão

Esta auditoria trata a representação atual do clube por textura consolidada como arquitetura provisória e incompatível com o novo requisito. Nenhuma nova imagem foi gerada e nenhuma lógica econômica foi removida.

A reconstrução deve preservar os dados e regras existentes, mas substituir a camada visual principal por uma cena composta por Nodes 2D editáveis. A primeira implementação ficará limitada a chão, paredes, entrada, recepção, salão, duas mesas, bar e loja.

## 1. Origem exata da imagem atual

Fluxo encontrado:

1. `ui/app.gd` faz preload de `res://ui/career/club_environment.tscn` na constante `CAREER_CLUB_ENVIRONMENT`.
2. `_populate_career_club()` instancia `CareerClubEnvironment`, conecta os sinais de melhoria/gestão e chama `configure(CareerManager.state)`.
3. `ui/career/club_environment.tscn` contém `ClubCanvas/EraVisual`, um `TextureRect` que ocupa todo o canvas, usa `EXPAND_IGNORE_SIZE` e `STRETCH_KEEP_ASPECT_COVERED`.
4. `ui/career/club_environment.gd` contém seis caminhos de imagens consolidadas do campus.
5. `_era_path(stage)` escolhe a imagem por estágio e, depois do estágio 6, por `club_business.architecture_style`.
6. `_load_era_texture_async()` pede a textura ao `LoadingManager` e atribui o resultado diretamente a `era_visual.texture`.
7. `_rebuild_hotspots()` cria `Button`s sobre `ClubCanvas/Hotspots`; `_create_hotspot_button()` posiciona cada botão por coordenadas normalizadas armazenadas em `HOTSPOT_POSITIONS`.
8. Os NPCs representativos são `Control`s desenhados por código e movimentados sobre `ClubCanvas/People`, também acima da textura.

Conclusão: o clube atual é uma imagem consolidada responsiva com UI sobreposta. Não existe geração procedural oculta do prédio em `app.gd`, não existe `Sprite2D` compondo o ambiente e não existe `Area2D` para instalações. O `app.gd` instancia a representação, mas não desenha o edifício principal.

Dependências secundárias:

- `LoadingManager` usa imagens do campus como arte de loading para `club`, `competition` e `story`.
- Bar, loja e treinamento possuem imagens consolidadas próprias em heróis criados por `_career_department_hero()` em `app.gd`.
- `club_depth.gdshader` ainda é carregado pelos testes, mas não está anexado ao `EraVisual` atual.

## 2. Scene Tree atual

A árvore persistida em `club_environment.tscn` contém:

```text
ClubEnvironment (VBoxContainer)
├── ClubCanvas (Control)
│   ├── EraVisual (TextureRect)
│   ├── HeaderShade (ColorRect)
│   ├── Header (Control)
│   ├── Development (ProgressBar)
│   ├── People (Control)
│   ├── Hotspots (Control)
│   └── EventBanner (Label)
├── EraCaption (Label)
└── ContextPanel (PanelContainer)
```

Não existem `Building`, `MainHall`, `Reception`, `Bar`, `Shop`, `Table01`, `Table02` ou áreas físicas equivalentes na Scene Tree.

## 3. Scripts e responsabilidades atuais

| Responsabilidade | Implementação atual | Estado persistido | UI atual | Impacto no gameplay | Representação visual atual |
|---|---|---|---|---|---|
| Instalações, níveis e obras | `CareerClubManager` | `club.facilities`, `club.construction_projects` | Club View e mensagens em `app.gd` | custo, prazo, manutenção, estágio | textura global, hotspot e texto |
| Desenvolvimento do prédio | `CareerClubManager.update_development()` | `development_score`, `development_stage` | barra e estágio | prestígio e progressão | troca da textura inteira |
| Economia | `CareerEconomyManager` e `CareerClubOperations` | `career_credits`, `transactions`, `reports` | Finanças e métricas | receitas, despesas, manutenção, salários | nenhuma representação física |
| Clientes | `CareerClubCustomers` | `club_business.customers` | métricas na tela principal | capacidade, satisfação, fidelidade e demanda | quantidade reduzida de NPCs sobre a imagem |
| Bar e loja | `CareerClubCommerce` | `club_business.inventory` | telas de produtos, preços e estoque | vendas, margem, demanda e caixa | imagem consolidada de departamento; nenhum objeto no mundo |
| Funcionários | `CareerClubOperations` | `club_business.staff` | tela de equipe | salários e eficiência por função | NPC genérico sem vínculo visual persistente com a instalação |
| Eventos e especialização | `CareerClubOperations` | eventos pendentes/histórico e especialização | tela de eventos e banner | demanda, reputação, satisfação e caixa | banner e hotspot |
| Treinamento | `CareerTrainingManager` | atividades, histórico e atletas | tela de treinamento | evolução, fadiga, moral e energia | imagem consolidada e hotspot |
| Academia de jovens | `CareerScoutingManager` e `CareerManager` | `academy` e nível da instalação | tela de academia | custo e qualidade do scouting | hotspot; nenhuma academia física |
| Arquitetura | `CareerClubOperations.set_architecture()` | `architecture_style` | três botões em `app.gd` | cosmético | troca de textura consolidada |
| Save/load | `CareerManager` + `SaveService` | dicionário `career` no save global | indireta | restaura toda a carreira | a textura é recalculada do estado após load |

## 4. Efeitos específicos das instalações

As quinze instalações são normalizadas para níveis de 0 a 5. Os efeitos confirmados no código são:

- `arena`: público, capacidade, receita de partidas e desenvolvimento;
- `reception`: capacidade de fila e perdas de atendimento;
- `bar` e `shop`: desbloqueio de produtos, vendas e composição de clientes;
- `storage`: capacidade de estoque;
- `vip` e `events`: capacidade e segmentos de público;
- `training`: progresso dos atletas e presença de segmentos profissionais;
- `recovery`: redução de fadiga no treinamento;
- `player_area`: proteção de moral no treinamento;
- `workshop`: desconto de manutenção diária e por partida;
- `office`: permite uma segunda obra simultânea em nível alto;
- `academy`: reduz custo e melhora resultados do scouting juvenil;
- `analysis`: atualmente só contribui para pontuação geral, custo/manutenção e ganho diário estimado; não foi encontrado efeito especializado;
- `trophy_room`: atualmente só contribui para pontuação geral, custo/manutenção e ganho diário estimado; troféus são persistidos separadamente;
- `events`, `vip`, `office`, `workshop` e demais instalações também entram no total genérico usado para estágio, manutenção e qualidade operacional.

Os dois últimos casos são lacunas funcionais específicas, não falhas de save ou da simulação existente. A migração visual não deve inventar efeitos novos sem uma decisão de design separada.

## 5. Problemas confirmados

### Bloqueadores arquitetônicos

1. `EraVisual` é a representação dominante e recebe uma única `Texture2D` do clube completo.
2. As instalações clicáveis são `Button`s posicionados sobre a imagem; não são objetos físicos.
3. Não existe `Area2D`, colisão ou interação associada a móveis/ambientes.
4. Upgrades alteram números, texto, um efeito de revelação e eventualmente a imagem global; não adicionam/removem Nodes físicos.
5. O painel contextual e os hotspots ficam permanentemente visíveis sobre o ambiente.
6. O texto de obra em `app.gd` afirma que trabalhadores e andaimes aparecem, mas a implementação atual mostra apenas estado visual genérico/hotspot sobre a textura.
7. As telas de bar, loja e treino ainda usam `TextureRect` com uma ilustração consolidada como herói.

### Componentes desconectados ou insuficientes

- `club_facility_room.tscn` existe e possui desenhos distintos para instalações, mas não é instanciado por nenhuma tela. O único consumidor encontrado é um teste que verifica se a cena carrega.
- Os móveis de `club_facility_room.gd` são gerados com `draw_rect`, `draw_line` e `draw_circle`; eles não aparecem como objetos selecionáveis na Scene Tree.
- `CareerClubNpc` é reutilizável como comportamento simples de rota, mas seu desenho atual é procedural e o Node é `Control`, não uma entidade de mundo 2D.
- O teste chamado de “visual” valida o carregamento de cenas, shader e texturas. Ele não confirma a presença de objetos físicos, `Area2D`, evolução de Nodes ou interação direta.

### Funcionalidades quebradas

Nenhuma quebra da lógica econômica, de obra ou persistência foi reproduzida na auditoria. O teste de gestão passou e o fluxo real abriu o clube, iniciou obra, fechou, salvou, encerrou o processo, recarregou o save e reabriu o clube.

O que está quebrado em relação ao novo requisito é a representação: Scene Tree física inexistente, upgrades sem composição de Nodes, instalações sem interação espacial e dependência de imagens consolidadas.

## 6. Componentes que podem ser reutilizados

Reutilizar sem mudança conceitual:

- `CareerClubManager`, inclusive níveis, obras, prazos e desenvolvimento;
- `CareerClubOperations`, `CareerClubCommerce` e `CareerClubCustomers`;
- `CareerTrainingManager`, `CareerScoutingManager` e economia da carreira;
- `CareerManager` como fachada de mutações e persistência;
- `SaveService`; o modelo atual já salva estado, não objetos individuais;
- sinais `facility_selected`, `facility_upgrade_requested` e `facility_manage_requested`;
- painel contextual atual, depois de separado do mundo e exibido somente após interação;
- `LoadingManager`, removendo apenas a dependência do campus consolidado como backdrop registrado pela cena principal;
- lógica de quantidade/rotas de NPCs, reescrita como componente `Node2D` leve.

Usar apenas como referência, não como visual final:

- `club_facility_room.gd`, pela correspondência instalação → elementos;
- `HOTSPOT_POSITIONS`, como referência inicial de layout;
- imagens consolidadas atuais, somente para comparação histórica ou loading temporário — nunca como Club World principal.

## 7. Nova arquitetura proposta

### Arquivos

```text
ui/career/club_world/
├── club_world.tscn
├── club_world.gd
├── club_visual_controller.gd
├── club_interactable.gd
├── components/
│   ├── pool_table.tscn
│   ├── entrance.tscn
│   ├── reception.tscn
│   ├── bar.tscn
│   └── shop.tscn
└── tests/
    └── club_world_prototype_test.gd
```

### Primeira Scene Tree

```text
ClubWorld (Control)
└── PhysicalWorld (Node2D)
    ├── Environment (Node2D)
    │   ├── Ground (Polygon2D)
    │   ├── Exterior (Node2D)
    │   ├── Walls (Node2D)
    │   └── Entrance (Node2D)
    └── Building (Node2D)
        ├── MainHall (Node2D)
        │   ├── Table01 (Node2D)
        │   │   └── InteractionArea (Area2D)
        │   └── Table02 (Node2D)
        │       └── InteractionArea (Area2D)
        ├── Reception (Node2D)
        │   └── InteractionArea (Area2D)
        ├── Bar (Node2D)
        │   ├── Counter (Node2D/Polygon2D)
        │   ├── Shelf (Node2D/Polygon2D)
        │   ├── BottleDisplay (Node2D)
        │   ├── Stools (Node2D)
        │   └── InteractionArea (Area2D)
        └── Shop (Node2D)
            ├── Counter (Node2D/Polygon2D)
            ├── Shelves (Node2D)
            ├── Displays (Node2D)
            └── InteractionArea (Area2D)
```

O root permanece `Control` para encaixe responsivo na UI atual. `PhysicalWorld` é escalado e centralizado somente em eventos de resize; não haverá recálculo em `_process()`. Nesta primeira fase não será usado `SubViewport` nem `Camera2D`, evitando render target adicional no Android. Pan/zoom futuro pode transformar `PhysicalWorld` diretamente.

Cada mesa e área será uma cena separada. Seus filhos serão Nodes persistidos no `.tscn`, não objetos criados integralmente em runtime e não uma textura consolidada. Sprites individuais poderão substituir componentes depois sem alterar controladores ou save.

### Responsabilidades

- `ClubWorld`: host responsivo e sinais públicos;
- `ClubVisualController`: lê uma fotografia do estado e aplica níveis, bloqueios, obras e visibilidade aos Nodes existentes;
- `ClubInteractable`: trata mouse/touch em `Area2D`, destaque e seleção;
- componentes/áreas: contêm somente composição visual e marcadores de níveis;
- `app.gd`: instancia `ClubWorld`, entrega o estado e responde aos sinais. Não cria móveis nem arquitetura;
- painel contextual: fica fora de `PhysicalWorld` e só aparece após seleção.

## 8. Reconstrução a partir do save

O save não precisa mudar. Ao abrir o clube:

1. `CareerManager` normaliza o estado;
2. `ClubWorld.configure(state)` recebe uma cópia somente para leitura;
3. `ClubVisualController` consulta `club.facilities` e `construction_projects`;
4. cada componente aplica `level`, `locked` e `under_construction`;
5. objetos de nível são ativados/desativados, sem salvar Nodes individuais.

Exemplo: `bar = 3` ativa o balcão ampliado, segunda prateleira, bancos adicionais e iluminação do nível 3. Uma obra ativa andaimes/sinalização do próprio `Bar`, mantendo o nível anterior até a entrega.

## 9. Sequência de migração sem regressão

1. Criar o protótipo físico independente, sem `TextureRect`, background do clube ou UI.
2. Persistir no `.tscn` apenas chão, paredes, entrada, recepção, salão, duas mesas, bar e loja.
3. Criar teste estrutural que falha se os Nodes obrigatórios ou suas `Area2D` não existirem.
4. Executar a cena isolada com UI desativada e capturar a saída.
5. Ligar o protótipo ao mesmo estado usado por `CareerClubEnvironment` e testar níveis 0–5, bloqueio e obra.
6. Substituir `CareerClubEnvironment` por `ClubWorld` na tela principal; não manter o mapa rasterizado como fallback visual.
7. Conectar seleção espacial ao painel contextual já existente.
8. Repetir obra, save, processo fechado, load e progressão.
9. Só depois acrescentar treino, VIP, eventos, troféus, oficina, escritório, depósito, área de jogadores, análise, recuperação e academia.
10. Migrar bar/loja/treino das imagens de herói para inspeção do espaço físico correspondente.

## 10. Critérios da primeira implementação

- nenhum `TextureRect` ou `Sprite2D` contendo o clube inteiro;
- Nodes persistidos e editáveis para chão, paredes, entrada, recepção, salão, duas mesas, bar e loja;
- bar e loja reconhecíveis sem labels ou cards;
- `Area2D` em mesas, recepção, bar e loja;
- nenhum botão sobre o mundo no teste sem UI;
- dois níveis visuais mínimos testáveis para bar e loja, mais estado de obra;
- reconstrução determinística a partir de `club.facilities`;
- contagem de Nodes e draw calls estável; nenhuma atualização contínua sem mudança de estado;
- teste estrutural, execução real, fluxo de obra, save/load e logs com zero warnings/erros.

## 11. Evidência da auditoria

- `run_club_management_tests.gd`: PASS;
- fluxo isolado `club-ui-smoke`: PASS;
- reinício completo `club-reload-smoke`: PASS;
- dois logs isolados finais: zero ocorrências de warning ou erro;
- nenhuma modificação de gameplay realizada durante esta auditoria.

## 12. Estado da primeira implementação

Após aprovação da auditoria, o protótipo físico foi implementado:

- `EraVisual`, `People` e `Hotspots` foram removidos da cena principal;
- `ClubWorld` substituiu a imagem consolidada;
- chão, paredes, entrada, recepção, salão, duas mesas, bar e loja existem como Nodes persistidos;
- mesas, recepção, bar e loja possuem `Area2D` com suporte a mouse e touch;
- o painel contextual permanece oculto até o jogador tocar em um objeto;
- níveis e obras ativam Nodes dentro dos componentes;
- a cena isolada não contém `TextureRect`, `Button` ou UI;
- o teste estrutural, a gestão, as 33 suítes e o fluxo real de save/reload passaram sem warnings ou erros.

As demais instalações não foram implementadas nesta fase, conforme o limite obrigatório do primeiro protótipo.

## 13. Revisão profissional baseada em referências idle/tycoon

Depois da validação do protótipo, foi realizada uma pesquisa separada de Hotel Empire Tycoon, Idle Theme Park Tycoon, Prison Empire Tycoon, Idle Supermarket Tycoon, Skylanders: Lost Islands e estudos de produção modular. As conclusões e links estão em `docs/CLUB_IDLE_REFERENCE_STUDY.md`.

A primeira ala foi então revisada sem ampliar o escopo de instalações:

- o prédio passou a usar um diorama 2.5D contínuo, com materiais e perspectiva consistentes;
- salão, bar, loja, recepção e entrada ganharam volume, acabamento e silhuetas funcionais;
- bar, loja, recepção e mesas agora possuem detalhes persistentes dos níveis 2–5;
- marcadores no mundo informam nível, operação, bloqueio e obra;
- a seleção usa contorno próprio e não clareia mais toda a instalação;
- poucos funcionários e visitantes percorrem rotas curtas por `Tween`, sem `_process()`;
- atores ocultos interrompem seus Tweens;
- os estilos `modern`, `classic` e `sporting` alteram materiais do prédio por evento;
- a barra de desenvolvimento recebeu acabamento coerente com o novo ambiente.

Nenhuma imagem externa ou asset pesquisado foi incorporado ao jogo. As referências foram usadas somente para compreender estrutura, progressão e hierarquia visual.
