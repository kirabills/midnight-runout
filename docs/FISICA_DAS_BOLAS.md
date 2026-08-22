# Física e rotação das bolas

## Arquitetura preservada

O jogo continua usando `PoolSimulation`, com passo fixo de 120 Hz e substeps dinâmicos. Não existe um segundo motor concorrente. `PhysicsProfile` é a fonte central dos coeficientes de tacada, pano, contato, tabela, efeito, caçapa, repouso, velocidade máxima e limite de substeps.

Cada `BallState` mantém posição e orientação anterior/atual, velocidade linear, velocidade angular 3D, `Quaternion` acumulado, estado `sliding`/`rolling`/`stopped`, spin e distância percorrida. A renderização interpola posição e orientação entre passos físicos.

Os corpos das bolas são esferas 3D reais renderizadas juntas em um único `SubViewport` transparente de 1000×500. A câmera ortográfica mantém alinhamento exato com a mesa 2D. Cada malha usa 32 segmentos por 16 anéis, MSAA 4× e uma textura esférica leve contendo cor, faixa e selos numerados repetidos ao redor do equador para legibilidade mobile. Os números usam filtragem linear sem mipmaps para evitar borrão no tamanho reduzido. Toda a textura gira com a esfera enquanto as luzes ficam no mundo. O viewport só é redesenhado quando alguma posição, orientação ou visibilidade muda, reduzindo o custo quando a mesa está parada.

## Modelo de gameplay

- A curva de potência exponencial mantém controle na faixa baixa e progressão contínua até o break.
- A tacada começa com deslizamento; o atrito de contato aproxima gradualmente velocidade linear e rotação de rolamento.
- O pano desacelera o rolamento e aplica amortecimento adicional apenas perto do repouso.
- Colisões bola-bola usam impulso de massas iguais, restituição dependente da velocidade e atrito tangencial limitado.
- Topspin e backspin produzem follow/draw depois do primeiro contato; side spin altera sobretudo a tangente de saída da tabela.
- Tabelas usam uma resposta normal/tangencial única, sem a antiga dupla perda de energia.
- A assistência de caçapa só atua junto à região de captura e é multiplicada pelo timestep.
- Faixa, círculos e números pertencem ao material da esfera 3D e giram fisicamente com a malha. Os selos percorrem a superfície conforme `distância / raio`; enquanto um vira para trás, outro entra no hemisfério visível. Sombra e highlight permanecem ligados à mesa, não ao material da bola.

## Calibração automática A–M

Execute:

```powershell
.\.tooling\godot\Godot_v4.7.1-stable_win64_console.exe --headless --path . --log-file .tooling\physics-calibration.log --script res://tests/run_physics_calibration.gd
```

Referência da calibração balanceada atual:

| Teste | Resultado observado |
|---|---|
| A, 16% | 244,3 u/s; repouso em 3,72 s |
| B, 55% | 639,2 u/s; repouso em 9,75 s |
| C, 100% | 1.220 u/s; repouso em 18,57 s isoladamente |
| D–G | retenção linear entre 92,8% e 93,5%, com separação angular coerente |
| H | impacto perpendicular retornou somente na normal |
| I | impacto diagonal reteve 87,6% da velocidade |
| J | topspin avançou a branca após o contato |
| K | backspin retornou a branca após o contato |
| L | side spin alterou a velocidade tangencial da tabela |
| M | 14 bolas do rack se moveram; sem aumento de energia; repouso em 7,85 s |

O cenário visual reproduzível usa `--visual-test-rolling --capture-ui` e salva três instantes em `.tooling/capture-rolling-1.png` a `3.png`.

## Debug

`debug/physics_visualizer` fica `false` em `project.godot`. Quando ativado em build de desenvolvimento, desenha vetores de velocidade, estado de contato, velocidade angular, spin, FPS e frequência fixa.
