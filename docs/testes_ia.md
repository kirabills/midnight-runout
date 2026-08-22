# Testes e validação da IA

## Suíte automatizada

Execute:

```powershell
.\.tooling\godot\Godot_v4.7.1-stable_win64_console.exe --headless --path . --log-file .tooling\ai-tests-current.log --script res://tests/run_tests.gd
```

A suíte inclui 21 grupos. O grupo modular da IA verifica:

- alvo legal mais baixo na bola 9;
- geometria exata da ghost ball a dois raios;
- rejeição de corredor bloqueado;
- direção de uma tacada reta;
- força dentro do envelope físico;
- disponibilidade de defesa ou saída com ataque bloqueado;
- progressão de erro e orçamento entre Beginner e Master;
- decisão dentro do orçamento de 250 ms do teste.

## Simulação IA contra IA

Execute 200 partidas abstratas, alternando bola 8 e bola 9:

```powershell
.\.tooling\godot\Godot_v4.7.1-stable_win64_console.exe --headless --path . --log-file .tooling\ai-simulation.log --script res://tests/run_ai_simulation.gd -- 200
```

O relatório JSON é salvo em `.tooling/ai_simulation_report.json`. Ele contém vitórias por nível, partidas não concluídas no limite, faltas, scratches, tipos de tacada e tempo médio da decisão. Essa simulação usa o planejador e um desfecho probabilístico para volume; ela detecta regressões e distribuições estranhas, mas não substitui os testes de integração no simulador físico completo.

## Checklist manual

- testar primeiro turno, bola na mão, pausa, reinício e saída durante o pensamento;
- observar pelo menos cinco partidas por dificuldade em 8 e 9 bolas;
- verificar que Beginner erra jogadas difíceis mais que retas fáceis;
- verificar que Professional não faz faltas sistemáticas nem usa força máxima sem motivo;
- verificar adversários defensivo, agressivo, técnico, especialista em efeito e tabelas;
- confirmar fluidez da qualidade Alta fixa em aparelho Android de entrada;
- habilitar o visualizador apenas em build de depuração e comparar corredor previsto com a mesa.
