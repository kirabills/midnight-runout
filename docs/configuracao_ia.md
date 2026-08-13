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

A qualidade computacional fica sempre em **Alta** e não aparece como escolha do jogador. Todos os níveis recebem o snapshot completo da mesa e avaliam ao menos uma rota por bola legal antes das variações. Essa garantia não torna todos os rivais iguais: os recursos de dificuldade continuam definindo profundidade, tipos de jogada disponíveis, quantidade de finalistas simuladas, tolerância a risco e dispersão de mira/força/efeito. Depois da análise, todos escolhem deterministicamente a melhor candidata disponível; personalidade muda os pesos estratégicos, não introduz uma escolha ruim por sorteio.

Não existe adaptação dinâmica escondida: a dificuldade escolhida permanece fixa durante a partida. A otimização para Android vem de orçamento limitado por perfil, simulação apenas das finalistas e análise geométrica barata, não de ocultar bolas da IA.
