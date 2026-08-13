# Relatório de aprimoramento da IA

## Antes e depois

| Área | Antes | Agora |
|---|---|---|
| Estrutura | arquivo monolítico de cerca de 1.400 linhas | controlador pequeno e módulos de análise, planejamento, simulação, dificuldade, personalidade e depuração |
| Geometria | ghost ball com corredores inconsistentes em alguns ramos | ghost ball de dois raios e margem configurável em todos os corredores novos |
| Decisão | quase sempre encaçapada direta | direta, tabela, saída, combinação, defesa e fallback legal |
| Física prevista | heurísticas de distância | integração fixa leve das melhores candidatas com colisões, pano, tabela e caçapas |
| Estratégia | valor imediato | ataque, chance, falta, scratch, posição da branca, próxima jogada, defesa e custo |
| Dificuldade | quatro níveis e erro uniforme | seis níveis; dispersão gaussiana escalada pela complexidade e orçamento separado |
| Rivais | personalidade cosmética | sete perfis estratégicos carregados dos NPCs existentes |
| UX | espera fixa | análise, escolha, preparação e animação curta, com cancelamento seguro |
| Android | mesmo custo em todo aparelho | qualidade Alta fixa; orçamento por dificuldade e simulação somente das finalistas |
| Diagnóstico | ausente | snapshot explicável, visualizador debug, métricas locais e lote IA contra IA |

## Evidência executada

- importação e compilação de scripts pelo editor Godot 4.7.1;
- suíte geral: 21 grupos aprovados;
- teste modular inclui alvo legal, ghost ball, bloqueio, força, alternativas e orçamento;
- simulação final de 200 partidas (seed 90210): 5.236 decisões, 7,57 ms por decisão, 14,55% de faltas, 2,44% de scratches e 7 partidas atingindo o limite;
- distribuição final: 3.417 diretas, 494 tabelas, 88 combinações, 321 saídas, 436 defesas, 280 fallbacks e 200 saídas de jogo;
- Hard venceu 133 e Normal 60 das partidas concluídas, confirmando a progressão nessa amostra;
- a física autoritativa e as regras existentes continuam sendo a fonte final do resultado.

Os números consolidados da última execução de 200 partidas ficam em `.tooling/ai_simulation_report.json`, evitando manter métricas obsoletas copiadas neste documento.

## Riscos residuais e próximos passos

Para uma evolução futura, as prioridades são calibrar a função de pontuação com telemetria local opt-in, reproduzir efeito lateral com maior fidelidade no simulador leve, gerar rotas de duas tabelas apenas para Master e adicionar testes instrumentados em aparelhos Android reais. Uma adaptação automática de dificuldade só deve ser considerada com opção visível, desligável e sem alterar regras ou física.
