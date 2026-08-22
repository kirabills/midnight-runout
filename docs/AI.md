# IA

A IA recebe somente os alvos legais calculados pelas regras e planeja a tacada em módulos. Ela sempre analisa o estado completo da mesa e reserva uma primeira rota para cada bola legal antes de aprofundar variações. Depois gera encaçapadas diretas, tabelas, combinações, saídas e defesas; pontua risco, scratch, posição da branca e próxima jogada; e valida as melhores candidatas numa simulação física leve. Uma simulação que não confirma o encaçape recebe penalidade forte, e uma opção claramente mais confiável domina uma alternativa marginalmente melhor pontuada. Uma encaçapada fisicamente confirmada também vence uma defesa apenas marginal; a defesa continua prioritária quando nenhuma rota ofensiva realmente cai. A dificuldade altera profundidade estratégica, orçamento por perfil e dispersão gaussiana de execução, enquanto a personalidade altera preferências estratégicas uma única vez no ranking central. Nenhum nível sorteia deliberadamente uma candidata pior.

No desktop, o snapshot imutável é processado por um worker dedicado e a SceneTree apenas consulta a conclusão a cada frame. No Android, onde Resources em workers mostraram instabilidade em alguns drivers, a mesma busca usa estados `SCAN_TABLE`, `EVALUATE_SHOTS` e `PREPARING`: cada tentativa de calibração ocupa uma fatia e há um `process_frame` entre tentativas. Nenhum caminho usa `wait_to_finish()` enquanto o worker está ativo, e Nodes nunca são acessados fora da thread principal.

Na bola na mão, a IA combina uma grade densa com posições derivadas da geometria de ghost ball para todas as bolas legais e caçapas. Cada posição é avaliada por melhor rota, segunda alternativa, quantidade de opções viáveis, folga de tabela e caçapa e, no Modo 61, valor numérico. O posicionamento não recebe erro artificial: a diferença entre níveis aparece na decisão e na execução da tacada seguinte.

Caçapas são ordenadas pela distância completa da branca e da bola-alvo, custo não linear do corte e qualidade do ângulo de entrada na boca. A força é obtida invertendo a mesma curva exponencial usada por `PhysicsProfile.shot_speed()`, incluindo atrito, perda no corte, restituição e tabelas. A melhor rota de cada bola legal recebe validação física e, quando necessário, uma busca curta aumenta a força até confirmar o encaçape com velocidade residual segura — não apenas até a bola quase parar na boca. A simulação também reproduz o desvio de contato causado pelo atrito entre bolas e procura uma pequena correção angular quando força adicional não resolve a rota. Depois da calibração, nenhuma dificuldade adiciona erro artificial à direção nem ao efeito lateral já validados, e a dispersão de força nunca pode reduzir a tacada abaixo da força mínima confirmada. Bolas já encaçapadas são removidas também dos corredores da previsão da jogada seguinte, evitando obstáculos fantasmas. Esse núcleo geométrico e físico é compartilhado por todas as dificuldades.

A validação reproduz os bicos e segmentos reais das tabelas, o funil das caçapas, a transição entre deslizamento e rolamento e o amortecimento da partida. Uma encaçapada só é confirmada quando a bola-alvo cai exatamente na caçapa planejada. Se o ataque não for confirmado, ele perde prioridade para uma defesa fisicamente válida; proximidade da caçapa, valor da bola ou bônus de vitória nunca podem transformar uma falha prevista em encaçapada segura. A velocidade validada é executada sem um multiplicador posterior, evitando que uma tacada correta seja enfraquecida depois do cálculo.

A saída usa força normalizada `0.92`. A calibração autoritativa no PC cobriu Iniciante, Fácil, Médio, Difícil, Profissional e Mestre com seus erros de execução: 60 de 60 racks cumpriram a exigência de quatro bolas nas tabelas, sem scratch. O valor anterior `0.84` ficou entre 0% e 50% de legalidade na mesma amostra.

Documentação detalhada:

- [Auditoria e pesquisa](auditoria_ia_sinuca.md)
- [Arquitetura](arquitetura_ia.md)
- [Configuração](configuracao_ia.md)
- [Testes](testes_ia.md)
- [Relatório antes/depois](relatorio_aprimoramento_ia.md)
