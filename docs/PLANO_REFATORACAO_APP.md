# REFATORAÇÃO AUTÔNOMA COMPLETA DE `ui/app.gd`

## OBJETIVO

Concluir integralmente a refatoração de `ui/app.gd`, transformando-o de
orquestrador monolítico em fachada da cena raiz.

Preservar integralmente comportamento, dados salvos, protocolos online,
física, IA, controles Android e compatibilidade existente.

A tarefa NÃO é concluída ao terminar uma etapa. O agente deve continuar
automaticamente pelas etapas seguintes até concluir TODO o checklist.

---

# REGRA ABSOLUTA DE EXECUÇÃO CONTÍNUA

Execute este plano como UMA ÚNICA TAREFA DE REFATORAÇÃO.

NÃO trate cada etapa, subetapa, arquivo ou entrega como uma tarefa separada.

Depois de cada alteração:

1. Inspecione o estado atual do projeto.
2. Verifique o que já foi concluído.
3. Identifique a próxima pendência do checklist.
4. Implemente essa pendência imediatamente.
5. Execute as validações aplicáveis.
6. Corrija imediatamente erros, warnings, regressões ou inconsistências.
7. Volte ao checklist.
8. Continue para a próxima pendência sem solicitar confirmação.

NUNCA encerre a tarefa apenas porque:
- uma etapa foi concluída;
- alguns arquivos foram alterados;
- um módulo foi extraído;
- os testes de uma etapa passaram;
- a implementação atual parece funcional;
- foi criado um resumo do progresso.

Uma etapa concluída significa apenas que a próxima etapa deve começar.

NÃO peça confirmação.
NÃO aguarde uma mensagem "continue".
NÃO apresente uma entrega intermediária como conclusão.
NÃO pare voluntariamente entre as etapas.
NÃO deixe a próxima etapa para uma execução futura.

A execução só pode ser considerada CONCLUÍDA quando TODOS os itens do
checklist estiverem concluídos e validados.

Se encontrar um erro, corrija-o e continue.
Se encontrar uma dependência faltante, resolva-a e continue.
Se uma abordagem causar regressão, reverta apenas a abordagem problemática,
corrija-a e continue.
Se houver código legado temporariamente necessário, mantenha-o até que sua
substituição esteja validada.

Somente interrompa se existir um bloqueio técnico real que impossibilite
qualquer progresso seguro. Nesse caso, registre exatamente o bloqueio e tudo
que já foi concluído.

---

# INVARIANTES

Durante TODA a refatoração:

- A cena inicial permanece `ui/main.tscn`.
- `PoolSimulation` não muda.
- Regras do jogo não mudam.
- IA não muda funcionalmente.
- IDs de conteúdo não mudam.
- Formato dos saves não muda.
- Dados existentes não são migrados para outro formato.
- Protocolos online não mudam.
- Multiplayer continua funcionando.
- Física não muda.
- Touch continua funcionando.
- Áreas seguras continuam funcionando.
- Teclado Android continua funcionando.
- Mira continua funcionando.
- Layout continua seguindo `MobileUIPolicy`.
- Não criar processamento por frame desnecessário para navegação, HUD ou
  layout.
- Não gerar APK.
- Não gerar AAB.
- Não substituir sistemas funcionais apenas por versões simplificadas.
- Não remover funcionalidades existentes para facilitar a refatoração.

---

# ARQUITETURA FINAL

```text
AppRoot
├── AppBootstrap
│   └── inicialização e conexões globais
│
├── AppLaunchRunner
│   └── smokes, fixtures e capturas fora do bootstrap de produção
│
├── AppNavigator
│   └── troca de telas, retorno, transições, scroll, safe area e modais
│
├── AppSession
│   └── estado efêmero da sessão de UI
│
├── AppUiSupport
│   └── fábrica de controles, previews e teclado virtual Android
│
├── MatchCoordinator
│   └── ciclo de vida e sinais da partida
│
├── MatchHud
│   └── HUD e controles touch reutilizáveis
│
├── MatchResultFlow + ProgressionUI
│   └── recompensas, resultado, XP e animações de progressão
│
└── Flows
	├── campanha
	├── carreira
	├── torneio
	├── desafio
	├── online
	└── comércio
