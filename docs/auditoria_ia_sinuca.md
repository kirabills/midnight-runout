# Auditoria da IA de sinuca

Data da auditoria: 9 de agosto de 2026.

## Diagnóstico do código anterior

A IA estava concentrada em `ai/pool_ai.gd` (aproximadamente 1.400 linhas). Ela já possuía uma base útil: cálculo de ghost ball, teste de corredor, escolha simples de caçapa, força aproximada e quatro níveis. Entretanto, quase toda decisão era uma encaçapada direta. Não havia uma simulação física interna para confirmar a jogada, planejamento explícito de posição da branca, combinações, tabelas, saídas, telemetria nem personalidades realmente executáveis.

Os principais defeitos encontrados foram:

- margens de corredor menores que o diâmetro real em trechos do código, permitindo falsos caminhos livres;
- escolha gulosa da tacada atual, sem valor mensurável para a próxima;
- dificuldade baseada principalmente em erro uniforme de ângulo e força, gerando erros com aparência programada;
- ausência de validação física do primeiro contato, scratch e resultado provável;
- mesmo comportamento estratégico para todos os rivais;
- custo de raciocínio sem orçamento separado para aparelhos Android;
- nenhuma explicação local da decisão e nenhum simulador de partidas em lote.

## Referências pesquisadas

O objetivo da pesquisa não foi copiar um concorrente, e sim identificar padrões que funcionam e falhas recorrentes.

| Referência | Evidência relevante | Decisão aplicada |
|---|---|---|
| [Midnight Pool — análise da GameSpot](https://www.gamespot.com/reviews/midnight-pool-review/1900-6121794/) | A IA que alterna sequências boas e falhas plausíveis foi elogiada como realista e divertida. | Erro gaussiano dependente da complexidade; nenhum erro arbitrário depois que a bola se move. |
| [Midnight Pool — análise da Pocket Gamer](https://www.pocketgamer.com/midnight-pool/review-8050/) | A crítica nota a inconsistência de acertar uma jogada quase impossível e errar uma trivial. | A chance e a dispersão agora derivam de distância, corte, tipo e nível; a IA não sorteia simplesmente “acerto/erro”. |
| [Virtual Pool 4 — página oficial](https://vponline.celeris.com/vp4offprod) e [edição iOS](https://vponline.celeris.com/vp4iosprod) | Física forte, carreira e rivais de Rookie a Champion. | Escada Beginner/Easy/Normal/Hard/Professional/Master e separação entre habilidade e orçamento computacional. |
| [Pure Pool — Steam](https://store.steampowered.com/app/300610/Pure_Pool/) | O jogo cria perfis DNA que representam estilos de jogadores. | Personalidades configuráveis e independentes do nível, sem usar coleta online. |
| [ShootersPool — site oficial](https://www.shooterspool.net/) | Controle da branca, estratégia, efeito e fidelidade das tabelas são tratados como partes centrais. | Pontuação de posição, força derivada da física, efeito moderado e candidatas de tabela/saída. |
| [Q-Ball Billiards Master — GameSpot](https://www.gamespot.com/reviews/q-ball-billiards-master-review/1900-2557994/) | Oponentes distintos jogam de maneiras diferentes, alguns em sequências e outros dominantes. | Multiplicadores de ataque, segurança, posição, risco, efeito e tabela por personalidade. |
| [PickPocket: A Computer Billiards Shark](https://www.sciencedirect.com/science/article/pii/S000437020700077X) e [paper aberto da Universidade de Alberta](https://webdocs.cs.ualberta.ca/~jonathan/PREVIOUS/Papers/Papers/pickpocket.pdf) | Bilhar é busca contínua e estocástica; o trabalho compara Monte Carlo e busca probabilística considerando ruído e dificuldade de execução. | Geração limitada de candidatas, previsão probabilística, validação das melhores e função de utilidade; não foi implementada uma árvore Monte Carlo completa por custo móvel. |
| [Ball Positioning in Robotic Billiards — IEEE](https://irep.ntu.ac.uk/id/eprint/31391/1/PubSub8899_Mathavan.pdf) | Precisão da encaçapada e posição vantajosa da branca são dois objetivos distintos. | `next_shot_quality`, previsão da branca e peso de posição separados do ataque. |
| [Spin Shots for a Robotic Billiard Player — ETH Zürich](https://www.research-collection.ethz.ch/entities/publication/96a3775c-14aa-46e0-831e-d6ac50c63ce8) | Efeito é especialmente útil para obter posição, não como ornamento. | Efeito só aparece a partir de perfis capazes de planejar e permanece moderado. |

## Conclusão da auditoria

A maior melhoria possível não era “aumentar a precisão”, mas tornar a decisão explicável e coerente: regras primeiro, geometria depois, risco e posição na pontuação, simulação somente nas finalistas e erro humano apenas na execução. Essa passou a ser a arquitetura implementada.

## Atualização: percepção completa e dificuldade coerente

Na atualização do Modo 61, a pesquisa foi complementada com o vídeo [Why Is It Difficult to Make Good Game AI? — AI and Games](https://www.youtube.com/watch?v=qCkqpRnk1oU) e a palestra em vídeo [To Err is to Play: Human Error and Game Design — GDC Vault](https://www.gdcvault.com/play/1025413/To-Err-is-to-Play). O primeiro reforça que uma IA de jogo precisa operar sobre um espaço de estados e ações coerente; o segundo separa falhas de usabilidade de erros que fazem parte do desafio pretendido. Junto aos trabalhos de bilhar computacional já listados, isso levou às decisões seguintes:

- nenhum nível deixa de observar bolas ativas ou usa uma configuração Econômica/Equilibrada escolhida pelo jogador;
- cada decisão cobre primeiro todas as bolas legais e só depois aprofunda caçapas alternativas, tabelas, combinações e defesas conforme o perfil;
- níveis mais baixos erram de forma dependente de distância, corte e complexidade e podem escolher uma alternativa próxima, mas plausível;
- a bola na mão usa a mesa inteira, posições de ghost ball para toda combinação legal e uma grade densa, pontuando melhor rota, segunda rota, quantidade de opções, bordas e caçapas;
- no Modo 61, o custo esperado de scratch considera os pontos transferidos e a possibilidade de entregar a vitória ao adversário.
