# Configuração da IA

## Dificuldades

Os recursos ficam em `ai/resources/difficulties`:

| Perfil | Comportamento esperado |
|---|---|
| Beginner | mesa inteira visível, mira competente, cortes conservadores e antecipação básica de posição; |
| Easy | reconhece encaçapadas, tabelas simples e algumas defesas; |
| Normal | equilíbrio entre ataque, posição e risco; |
| Hard | simula mais finalistas e aceita tabelas/combinações justificadas; |
| Professional | baixa dispersão, melhor controle da branca e defesa; |
| Master | maior orçamento e consistência, sem acesso a informação escondida. |

Os parâmetros expostos incluem dispersão de mira/força/efeito, corte máximo, margem do corredor, candidatos, simulações, passos, profundidade, sucesso mínimo, pesos estratégicos, frequências e tempo de pensamento.

## Personalidades

Os recursos em `ai/resources/personalities` são `strategic`, `aggressive`, `defensive`, `technical`, `unpredictable`, `spin_specialist` e `bank_specialist`. O texto de personalidade já existente nos NPCs é convertido para um desses perfis. Nível e personalidade são eixos diferentes: dois rivais Hard podem tomar decisões distintas sem que um receba precisão impossível.

## Qualidade no Android

Todos os níveis recebem o snapshot completo da mesa. No Android, o orçamento computacional é reduzido proporcionalmente (candidatas, finalistas e passos), mas o repertório permitido pelo perfil continua existindo e nenhuma bola é ocultada. A busca é incremental: geração geométrica, avaliação física e seleção são separadas, e cada tentativa física devolve o controle ao frame seguinte.

Não existe adaptação dinâmica escondida da dificuldade. A dificuldade escolhida permanece fixa durante a partida; o ajuste mobile limita custo, não regras, informação ou precisão física da mesa.
