# Auditoria narrativa — A Última Tacada

Data da reformulação: 23 de agosto de 2026

## Premissa final

O Modo História acompanha a busca do protagonista por Miguel Valença, seu pai, desaparecido depois de ser responsabilizado pela fraude que destruiu a Liga Midnight. A investigação atravessa 60 adversários em seis distritos. Cada vitória conquista acesso a um novo depoimento, pista ou contradição; nenhuma missão paralela substitui a sinuca como ação dramática central.

Miguel não é tratado como herói perfeito nem como vilão simples. As provas revelam decisões discutíveis, tentativas de proteger pessoas e participação parcial em acordos do circuito. O reencontro final permite que o jogador julgue essa ambiguidade a partir das próprias escolhas.

## Estrutura dos seis atos

| Ato | Distrito | Tema | Função narrativa |
|---|---|---|---|
| I | Bairro Veludo | Mistério | Estabelece o abandono, as apostas altas e as primeiras versões incompatíveis sobre Miguel. |
| II | Distrito Cobalto | Submundo | Expõe partidas clandestinas, dívidas, intermediários e o custo de conseguir informação. |
| III | Galeria Retrô | Poder | Mostra a manipulação do circuito profissional, da transmissão e das carreiras dos jogadores. |
| IV | Terraço Aurora | Memória | Reconstrói a noite decisiva por depoimentos falhos e lembranças contraditórias. |
| V | Cassino Meridian | Conspiração | Liga clubes, apostas, imóveis e testemunhas ameaçadas, revelando a participação ambígua de Miguel. |
| VI | Circuito Eclipse | Confronto | Reúne provas e pessoas, traz Miguel de volta e transforma a última partida em decisão moral. |

## Progressão obrigatória

- Cada distrito contém exatamente dez NPCs.
- O jogador precisa vencer o NPC atual para liberar o próximo; conversar ou perder não avança a campanha.
- O próximo distrito só abre após as dez vitórias do distrito anterior.
- A validação existe tanto na apresentação dos cards quanto no início da partida, impedindo atalhos por chamadas diretas da interface.
- Os 60 IDs persistentes (`n00` a `n59`) foram preservados para manter saves existentes compatíveis.
- Partida rápida, modos especiais e testes do editor não registram vitória na campanha.

## Modalidades sorteadas

Cada confronto sorteia sua modalidade somente quando a partida começa. O diálogo não anuncia estilo de jogo do NPC e não afirma que a mesa escolheu uma regra. A distribuição ponderada é:

| Modalidade | Chance |
|---|---:|
| Bola 8 | 25% |
| Bola 9 | 20% |
| Bola 10 | 15% |
| Modo 61 | 25% |
| Par ou Ímpar brasileiro | 15% |

A Bola 10 adapta aos controles atuais a ordem crescente da WPA e só permite vitória quando a 10 é a última bola. No Par ou Ímpar, as bolas 2–14 formam o grupo par, 3–15 o grupo ímpar e a bola 1 é o castigo final.

## Escolhas e consequências

As decisões aparecem em pontos de virada e não exibem rótulos de “certo” ou “errado”. O estado persistente registra escolhas por NPC, relações de confiança, respeito, medo e hostilidade, pistas, itens, flags narrativas e finais já vistos. Consequências tardias alteram falas e a resolução, sem substituir a exigência de vencer na mesa.

Pontos principais de escolha: entrada no circuito clandestino, destino de testemunhos e documentos, proteção de informantes, negociação com a conspiração, postura diante das provas contra Miguel e decisão final depois do reencontro.

## Finais auditados

| ID persistente | Resultado |
|---|---|
| `champion` | O Campeão — vence o circuito e assume publicamente o resultado. |
| `truth` | A Verdade — prioriza a exposição completa do caso. |
| `silence` | O Silêncio — protege pessoas, mesmo deixando parte da história oculta. |
| `new_owner` | O Novo Dono — toma o controle do circuito sem aderir ao acordo da conspiração. |
| `traitor` | O Traidor — aceita o acordo e usa a vitória para consolidá-lo. |
| `sacrifice` | O Sacrifício — abre mão da própria reputação para preservar provas ou testemunhas. |
| `last_shot` | A Última Tacada — final secreto obtido ao reunir todas as pistas e sustentar uma rota específica de proteção, infiltração e confronto honesto. |

Todos os sete finais possuem condições determinísticas e foram cobertos por teste automatizado.

## Auditoria dos 60 NPCs

Cada registro possui nome único, apresentação visual compatível com seu retrato, papel narrativo, relação com outros personagens, pista individual, nível de segredo, contexto e objetivo da partida. Os 60 nomes e IDs são únicos. A revisão dos quatro atlas de retratos corrigiu nomes e flexões que não combinavam com a apresentação visual, sem trocar nenhum ID e sem invalidar progresso salvo.

As falas antigas que tratavam Miguel como mentor foram reescritas para a relação pai–filho. Também foram removidas referências residuais ao enredo anterior, e os pronomes dos personagens revisados foram conferidos nas falas centrais.

## Persistência e compatibilidade

O save foi migrado para a versão 8. Existem três slots independentes para o Modo História. A campanha existente é migrada automaticamente para o slot 1, sem perder NPCs derrotados, escolhas ou pistas. Moedas, tacos, estatísticas e configurações continuam compartilhados. Cada slot guarda região, vitórias, escolhas, relações e final próprios. “Nova campanha” afeta somente o slot ativo.

## Interface e Android

O botão principal agora se chama “Modo História” e abre a tela de saves, oferecendo continuar a campanha ativa, carregar outro slot ou começar em um espaço vazio. As opções usam botões com altura mínima de 58 px e rolagem por toque. O sistema é orientado a eventos: não acrescenta buscas recorrentes na árvore nem processamento narrativo por frame. As verificações de desbloqueio percorrem apenas os dez NPCs do distrito exibido.

## Validação

O teste dedicado verifica 60 NPCs, seis distritos, dez adversários por distrito, IDs e nomes únicos, relações válidas, bloqueio sequencial obrigatório, rota completa sem softlock, serialização das escolhas e acesso aos sete finais. A interface de escolhas também foi capturada e inspecionada em execução real do projeto.

Comando de teste dedicado:

```powershell
& 'C:\Users\Alexandre-PC\Desktop\Godot_v4.7.1-stable_win64.exe' --headless --path . --script res://tests/run_story_campaign_tests.gd
```

Não é necessário exportar o projeto para executar esta validação.
