# Diretriz permanente: Android em primeiro lugar

Este projeto é **mobile-first**. Toda alteração deve ser projetada desde o início para aparelhos Android de entrada e intermediários; Android não é uma adaptação posterior.

## Ordem obrigatória de prioridade

1. Funcionalidade correta.
2. Responsividade dos controles e do touch.
3. Desempenho e estabilidade no Android.
4. Qualidade visual.

Quando uma melhoria estética pequena causar perda perceptível de desempenho, priorize o desempenho.

## Avaliação antes de implementar

Avalie antecipadamente:

- CPU, GPU, memória e alocações;
- frame time e possíveis spikes, não apenas FPS médio;
- atualizações por frame, Nodes e draw calls;
- física, IA, touch, mira e cálculos de UI/HUD;
- shaders, partículas, animações e efeitos visuais.

Prefira cache, reutilização de dados, sleeping, processamento somente quando necessário e trabalho assíncrono ou distribuído entre frames. Não adicione processamento pesado ou repetitivo a `_process()`, buscas recorrentes na `SceneTree`, criação/destruição excessiva de Nodes, atualizações de HUD sem mudança ou simulações redundantes.

## Regras por sistema

- **Touch e mira:** resposta imediata, áreas de toque preservadas e somente os cálculos indispensáveis durante o movimento do dedo.
- **UI:** não recalcular layout continuamente; atualizar apenas em eventos ou quando os dados mudarem.
- **Física:** manter precisão e consistência. Otimizar com sleeping, cache e eliminação de cálculos redundantes, nunca reduzindo a qualidade física.
- **IA:** nunca congelar a thread principal. Trabalho pesado deve usar threads seguras, processamento assíncrono ou execução incremental entre frames.
- **Gráficos:** oferecer escalabilidade `LOW`, `MEDIUM` e `HIGH` quando necessário. Reduzir primeiro sombras, partículas, efeitos secundários e qualidade de shaders. Não reduzir precisão dos controles, da mira, da física ou o tamanho mínimo das áreas de toque.

## Critérios de aceite e testes

Meta de frame time:

- 60 FPS: aproximadamente 16,6 ms por frame;
- 30 FPS: aproximadamente 33,3 ms por frame.

FPS médio alto não compensa spikes de 100–200 ms. Alterações significativas devem ser verificadas quanto a frame time, spikes, FPS, memória, travamentos, atraso no touch/mira e congelamentos da IA. Se houver regressão significativa no Android, procure uma implementação alternativa antes de considerar a tarefa concluída.

Antes de finalizar qualquer alteração, carregue o projeto no editor e verifique o console. Resolva todos os warnings e erros originados pelos scripts ou recursos do projeto; mensagens externas do sistema/editor devem ser identificadas separadamente e nunca confundidas com problemas do jogo.

O resultado esperado combina visual bonito, controles precisos, responsividade, boa física, IA fluida, baixo custo de processamento e estabilidade em aparelhos fracos.
