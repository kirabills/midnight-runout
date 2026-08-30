# Modo Carreira — Treinador

## Arquitetura

O modo carreira é uma camada aditiva. `CareerManager` orquestra estado e persistência, enquanto os módulos em `career/` tratam atletas, temporada, clube, economia, transferências, treino, ranking, patrocinadores, scouting, eventos e simulação rápida.

Partidas jogadas e assistidas reutilizam `PoolSimulation`, `PoolAI`, regras e física existentes. A camada `CareerAIStrategy` cria cópias temporárias de `AIDifficultyProfile` e `AIPersonalityProfile`; nenhum parâmetro global da IA é alterado. No modo assistir, os dois atletas usam a IA existente na mesa real. O botão **Assumir** interrompe apenas o controle automático do atleta local.

## Save e economias

O save global está na versão 11 e possui a chave aditiva `career`. O estado interno da carreira está na versão 4. Saves anteriores recebem valores padrão e têm temporada, mercado, notícias e gestão comercial do clube enriquecidos sem remover progresso antigo.

`career_credits` paga salários, instalações, viagens, scouting e contratações. Cosméticos e passe permanecem exclusivamente na Loja Oficial existente e no save global. A carreira usa a aparência do taco global equipado, sem inventário, saldo premium ou catálogo cosmético paralelo. Durante partidas e treinos da carreira, as capacidades do taco são normalizadas para o item gratuito inicial; só o visual equipado é preservado.

## Sistemas entregues

- criação do clube, níveis de instalação e sala de troféus;
- primeira ala física do clube construída com Nodes 2D: entrada, recepção, salão, duas mesas, bar e loja;
- clientes agregados por perfil, preço livre, demanda, estoque, funcionários, custos diários, relatórios e eventos de gestão;
- elenco, atributos, personalidade, forma, confiança, energia, fadiga e potencial;
- mercado profissional com scouting, lista de observação, taxa, salário, agente, luvas, empréstimos, agentes livres, propostas de saída e renovação contratual;
- temporadas com oito rodadas de liga e dois torneios, classificação de oito clubes, promoção, rebaixamento e pirâmide de seis níveis até o Campeonato Mundial;
- jogar, assistir IA × IA, assumir a partida e simular;
- treino pré-partida na mesa física, bônus temporário e fadiga;
- estratégia do treinador e análise do adversário;
- ranking mundial, reputação, patrocinadores, notícias estruturadas por editoria, fonte e prioridade, além de finanças;
- interface central responsiva e acesso à Loja Oficial.

## Gestão esportiva profissional

`CareerSeasonManager` mantém dez eventos por temporada para preservar custo e duração: oito partidas pontuáveis da liga e dois torneios eliminatórios decisivos. Cada evento registra estágio, local, mando, transmissão, premiação e viagem. A tela de Competições apresenta classificação ao vivo, zonas de acesso e rebaixamento, copas ativas e a pirâmide completa: Circuito Regional, Liga Nacional, Circuito Internacional, Liga Internacional, Liga Mundial e Campeonato Mundial.

`CareerTransferManager` gera nove relatórios determinísticos por janela. Cada atleta possui clube, situação contratual, função tática, taxa solicitada, salário, agente, interesse e confiança do scouting. A negociação exibe todo o impacto financeiro antes da confirmação. Também existem lista de observação, propostas recebidas e renovação por três temporadas.

O calendário usa cards com semana, competição, fase, adversário, mando, cidade, transmissão, prêmio e resultado. O feed editorial possui matéria principal, editorias, fonte, contexto temporal, prioridade e até 40 publicações persistidas.

## Limites e próximos incrementos

- contrapropostas com valores digitados e cláusulas individuais ainda usam a cotação recomendada pelo agente;
- os dois torneios da temporada representam a fase decisiva em uma partida; chaves completas com várias rodadas permanecem como incremento futuro;
- a comissão esportiva e os funcionários comerciais são sistemas separados; evolução individual avançada dos funcionários ainda pode ser ampliada;
- treino, VIP, eventos, troféus, oficina, escritório, depósito, área dos jogadores, análise, recuperação e academia ainda precisam migrar para componentes físicos na Scene Tree;
- objetivos e bônus de patrocinador são persistidos, mas a liquidação automática do bônus ao fim da temporada ainda é um incremento futuro;
- o passe possui somente a estrutura global de save; compra e resgate na Loja Oficial ainda são um incremento futuro e devem continuar sem vantagem competitiva.

## Desempenho Android

Menus são atualizados por eventos e reconstruídos somente durante navegação. Não existe `_process()` da carreira. Simulações rápidas usam aritmética constante e um único RNG, sem Nodes ou física paralela. Partidas assistidas reutilizam o orçamento incremental/thread já existente da IA; no Android permanece a execução incremental segura definida pelo projeto. O estado salvo é limitado a 40 notícias, 50 transações, nove atletas por janela e dez eventos por temporada.

## Arquivos

Criados: `autoload/career_manager.gd`, os gestores em `career/`, `tests/run_career_tests.gd` e este documento.

Modificados: `project.godot` (autoload), `autoload/save_service.gd` (save v10), `ui/app.gd` (fluxo e UI), `gameplay/physics/pool_simulation.gd` (IA × IA isolada e assumir) e `export_presets.cfg` (AAB ARM64 coerente com a documentação Android e a suíte existente).

## Testes executados

- editor Godot 4.7.1 carregou o projeto sem erro ou warning de script;
- `run_tests.gd`: 33 suítes existentes aprovadas;
- `run_career_tests.gd`: isolamento, temporada, competições, mercado, notícias, simulação, economia e Loja Oficial aprovados;
- smoke integrado: mesa real, IA × IA, assumir, treino temporário, cosmético neutro e save aprovados;
- campanha: 60 NPCs, 6 distritos e 7 finais aprovados;
- rede EOS e abertura da IA aprovadas;
- calibração física A–O aprovada;
- simulação de 10 partidas/479 decisões: 72,49 ms por decisão e 15,66% de faltas;
- perfil incremental Android: pico de fatia 10,65 ms; física com p95 de 0,48 ms.

O ambiente isolado emitiu mensagens externas sobre o repositório de certificados do Windows e sobre a impossibilidade de gravar preferências do editor em `AppData`; não são mensagens originadas por scripts ou recursos do jogo. Alguns executores de teste também reportam Resources/ObjectDB no encerramento forçado do processo, após resultado aprovado.

## Riscos de regressão

O maior ponto de atenção é o caminho assistir/assumir, pois acrescenta um segundo controlador `PoolAI` à mesma instância física. Ele fica desativado fora da carreira e foi coberto pelo smoke integrado. A chave `career` é aditiva, e a migração não remove ou renomeia campos antigos. Mercado, notícias e calendários possuem limites pequenos para evitar crescimento indefinido do JSON. Novas regras de jogo devem continuar sendo integradas à carreira por contexto, sem duplicar física ou planejamento de tacadas.
