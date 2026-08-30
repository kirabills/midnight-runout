# Gestão evolutiva do clube

## Arquitetura integrada

O clube continua dentro do estado do Modo Carreira. `CareerManager` é o único orquestrador e persiste a chave aditiva `club_business`; não existe saldo, calendário ou save paralelo.

- `CareerClubManager`: instalações, obras, nível composto, custos, manutenção incremental e retorno estimado.
- `CareerClubCustomers`: população agregada, segmentos, capacidade, satisfação, fidelidade e demanda pós-resultado.
- `CareerClubCommerce`: catálogo do bar/loja, estoque, custo, preço livre, recomendação, demanda e vendas.
- `CareerClubOperations`: funcionários, despesas diárias, relatórios, eventos com decisão e especializações.
- `CareerClubEnvironment`: host da UI contextual e integração do estado com o mundo físico.
- `CareerClubWorld`: ambiente 2D composto por Nodes editáveis, componentes instanciados e interação por `Area2D`.

## Ciclo econômico

A simulação roda somente quando o dia da carreira avança. O público é calculado por capacidade, instalações, reputação, prestígio, satisfação, fidelidade, fim de semana e momento esportivo. Os segmentos alteram a procura do bar e da loja. Cada produto compara preço atual, preço médio, qualidade, popularidade, prestígio, reputação, fidelidade e eficiência da equipe.

O custo do estoque é pago na reposição. A receita entra quando o item é vendido. Manutenção, energia e salários são debitados por dia; caixa insuficiente gera despesa não paga e dano de reputação. Relatórios preservam no máximo 28 dias, e notícias/decisões mantêm limites próprios.

## Progressão visual

A representação principal não usa mais uma textura consolidada do clube. `ClubWorld` persiste no `.tscn` chão, paredes, entrada, recepção, salão, duas mesas, bar e loja como Nodes independentes. Mesas, recepção, bar e loja possuem `Area2D`; o painel contextual só aparece depois da interação com o objeto.

O primeiro protótipo implementa a ala física básica. A revisão profissional reorganiza essa ala como um diorama 2.5D contínuo, com perspectiva, pisos, paredes, iluminação, placas e circulação coerentes. Níveis 2–5 ativam equipamentos e acabamento dentro do próprio componente; obras ativam cobertura e andaimes no objeto correspondente. O estado continua vindo exclusivamente de `club.facilities` e `construction_projects`; Nodes individuais não são adicionados ao save.

Marcadores físicos informam nível, operação, bloqueio e obra sem usar botões sobre o cenário. Uma população pequena de funcionários e visitantes comunica a operação por rotas curtas em `Tween`; atores ocultos interrompem seus Tweens. Não há `SubViewport`, câmera 3D, render target ou atualização em `_process()`. O `PhysicalWorld` é escalado e centralizado somente no evento de resize.

A direção foi definida após o estudo documentado em `docs/CLUB_IDLE_REFERENCE_STUDY.md`. O padrão adotado combina diorama modular, evolução visível no espaço, densidade operacional e UI subordinada ao prédio, mantendo paleta própria de madeira, verde, latão e carvão.

## Loading global

`GlobalLoadingManager` é um autoload `CanvasLayer` que bloqueia input somente durante carregamentos reais. Recursos já em cache retornam imediatamente; operações assíncronas só exibem a tela após 90 ms, evitando flashes artificiais. A barra usa o progresso agregado informado pelo `ResourceLoader`, com mensagens, dicas e artes por contexto (`club`, `shop`, `bar`, `competition`, `story` e `training`). As artes de departamento são mantidas apenas depois do primeiro uso; o preload inicial continua restrito a scripts e recursos globais essenciais.

## Save e migração

O estado interno da carreira está na versão 4. Saves anteriores são enriquecidos por normalização aditiva. Campos ausentes de clientes, inventário, preços, equipe, relatórios, eventos e especialização recebem defaults, sem remover instalações, elenco, temporada ou progresso anterior.

## Controles e telas

A tela principal dá prioridade ao prédio e mantém uma navegação lateral compacta no desktop. Em telas estreitas, a navegação passa para um grid de três colunas. Visão geral e instalações reutilizam a mesma cena; Loja, Bar, Finanças, Funcionários e Eventos são telas separadas. As áreas físicas possuem polígonos de colisão dimensionados para touch e os demais botões preservam pelo menos 54 px.

## Validação

- teste estrutural do `ClubWorld`: Nodes obrigatórios, ausência de `TextureRect`/`Button`, `Area2D`, toque, contorno de seleção, marcadores, atores, arquitetura, evolução e reconstrução por JSON;
- teste de gestão: obras, clientes, preços, estoque, equipe, eventos, relatórios, arquitetura, JSON e cenas;
- suíte geral: 33 suítes;
- carreira: 20 temporadas e centenas de partidas;
- abertura do editor e compilação dos shaders sem erro;
- captura real das telas de clube, comércio e funcionários em 1280 × 720;
- perfil de desempenho: física abaixo de 1 ms no p95 no ambiente de teste.
