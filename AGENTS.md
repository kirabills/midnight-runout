# Diretriz permanente: Android em primeiro lugar

Este projeto é **mobile-first**. Toda alteração deve ser projetada desde o início para aparelhos Android de entrada e intermediários; Android não é uma adaptação posterior.

## Ordem obrigatória de prioridade

1. Funcionalidade correta.
2. Responsividade dos controles e do touch.
3. Desempenho e estabilidade no Android.
4. Qualidade visual.

Quando uma melhoria estética pequena causar perda perceptível de desempenho, priorize o desempenho.

## Regra permanente: arquitetura modular

- Não concentrar funcionalidades, regras de negócio, construção de telas ou fluxos extensos em `ui/app.gd`.
- `app.gd` deve atuar apenas como composição e coordenação de alto nível: manter o estado compartilhado indispensável, inicializar módulos e encaminhar chamadas.
- Cada sistema novo ou ampliado deve ficar em um módulo próprio, com responsabilidade clara, API pequena e testes proporcionais ao risco.
- Telas, fluxos, serviços, controladores e renderizadores devem ser separados quando tiverem ciclo de vida ou motivo de mudança diferente.
- É proibido contornar a modularização adicionando grandes blocos de funções auxiliares, regras específicas de modo ou construção detalhada de UI em `app.gd`.
- Antes de concluir uma alteração, verificar o diff de `app.gd`; qualquer crescimento precisa ser mínimo, justificável e apenas de integração.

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
- **Entrada de texto no Android:** todo `LineEdit` ou `TextEdit` deve abrir explicitamente o teclado virtual ao receber foco ou toque. Novos campos devem usar o construtor centralizado do projeto e preservar foco, cursor, tipo de teclado e limite de caracteres.
- **UI:** não recalcular layout continuamente; atualizar apenas em eventos ou quando os dados mudarem.
- **Física:** manter precisão e consistência. Otimizar com sleeping, cache e eliminação de cálculos redundantes, nunca reduzindo a qualidade física.
- **IA:** nunca congelar a thread principal. Trabalho pesado deve usar threads seguras, processamento assíncrono ou execução incremental entre frames.
- **Gráficos:** oferecer escalabilidade `LOW`, `MEDIUM` e `HIGH` quando necessário. Reduzir primeiro sombras, partículas, efeitos secundários e qualidade de shaders. Não reduzir precisão dos controles, da mira, da física ou o tamanho mínimo das áreas de toque.

## Regra absoluta: assets e previews fiéis à implementação

Esta regra é obrigatória em toda alteração visual ou funcional:

- Antes de gerar, pesquisar, escolher ou reutilizar qualquer asset, inspecione a implementação real afetada, os dados consumidos pelo gameplay e o resultado visual em execução.
- Todo preview deve representar o item específico e os mesmos parâmetros visuais ou funcionais usados no jogo. É proibido usar a mesma imagem genérica para itens cujas alterações sejam diferentes.
- Previews de mesas, tecidos, bolas, tacos, efeitos e power-ups devem evidenciar sua alteração real; cor, material, emissão, estilo, evento de ativação e função não podem ser inventados ou ignorados.
- Se um asset não consegue representar fielmente o comportamento implementado, não o use. Prefira renderização derivada dos dados reais ou produza um asset individual somente depois da inspeção.
- Nunca remova ou esconda o preview para contornar falta de fidelidade. Corrija o preview na origem.
- É proibido concluir com diagramas esquemáticos, placeholders, wireframes ou elementos com aparência de protótipo quando a interface final exigir apresentação profissional.
- Quando o preview promete mostrar o resultado no jogo, ele deve reutilizar o renderer, os materiais, os shaders, a geometria e o loadout reais sempre que tecnicamente possível; uma aproximação desenhada à parte não é considerada fiel.
- Depois de implementar, abra e compare em execução real todas as categorias e variações afetadas antes de concluir.

## Regra absoluta: APK e AAB somente sob solicitação

- Nunca gere, exporte, assine, substitua ou atualize um arquivo APK ou AAB sem uma solicitação explícita do usuário para produzir esse artefato.
- Pedidos para implementar, testar ou validar recursos Android não autorizam a geração de APK ou AAB.
- Sem essa autorização, valide o comportamento com testes, execução local, configurações do projeto e inspeções que não produzam pacotes Android.
- Se uma exportação for iniciada por engano, interrompa-a e remova somente o artefato criado por essa tentativa.

## Critérios de aceite e testes

Meta de frame time:

- 60 FPS: aproximadamente 16,6 ms por frame;
- 30 FPS: aproximadamente 33,3 ms por frame.

FPS médio alto não compensa spikes de 100–200 ms. Alterações significativas devem ser verificadas quanto a frame time, spikes, FPS, memória, travamentos, atraso no touch/mira e congelamentos da IA. Se houver regressão significativa no Android, procure uma implementação alternativa antes de considerar a tarefa concluída.

## Regra absoluta: zero warnings e zero erros reais

Esta regra é obrigatória em toda tarefa, sem exceção:

- Nunca considere apenas a abertura headless do editor como validação suficiente. Ela pode não recompilar scripts ou executar caminhos usados pela cena principal.
- Antes de concluir, execute a cena principal e pelo menos um fluxo real diretamente afetado pela alteração. Mudanças de inicialização ou loading devem incluir uma inicialização completa desde o processo fechado.
- Verifique o painel `Debugger`, a saída de execução e os logs mais recentes do Godot. Limpe entradas históricas antes da execução final para não confundir mensagens antigas com o estado atual.
- Todo warning originado pelo projeto deve ser corrigido, incluindo parâmetros não utilizados, nomes que sombreiam membros da classe base, identificadores que sombreiam funções nativas e inferências inseguras. Warnings são tratados como falhas de aceite.
- É proibido esconder o problema desativando warnings, reduzindo sua severidade, limpando o painel sem corrigir a origem ou usando anotações de supressão apenas para fazer a mensagem desaparecer.
- Todo erro de runtime deve ser reproduzido e corrigido na origem. Testes unitários aprovados não compensam erro na inicialização, navegação, carregamento assíncrono ou cena principal.
- Depois da correção, repita a inicialização real, o fluxo afetado e as suítes proporcionais ao risco. Só finalize quando essa última execução estiver limpa.
- Mensagens comprovadamente externas — sistema operacional, driver, editor ou addon de terceiros — devem ser identificadas separadamente com evidência. Nunca as classifique como externas apenas por suposição.
- Se uma verificação paralela falhar porque outra instância do editor bloqueou uma DLL, isso não prova defeito nem limpeza do projeto. Use a execução normal disponível e relate o bloqueio separadamente; não encerre o editor do usuário sem autorização.

O relatório final deve dizer quais execuções reais foram feitas e confirmar explicitamente o estado de warnings e erros. Se alguma verificação obrigatória não puder ser realizada, a tarefa não pode ser declarada concluída.

O resultado esperado combina visual bonito, controles precisos, responsividade, boa física, IA fluida, baixo custo de processamento e estabilidade em aparelhos fracos.
