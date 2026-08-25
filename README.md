# Midnight Runout

Midnight Runout é um jogo original de sinuca para Android e PC, feito em Godot 4 com GDScript tipado. A versão atual entrega Bola 8 contra IA ou outro jogador em salas online, Modo História, prática e cinco desafios especiais com controles equivalentes por touch e mouse.

## O que está jogável

- Física própria em passo fixo de 120 Hz, com substeps, atrito, restituição e spin.
- Mesa moderna em camadas, seis caçapas com profundidade, bola branca e quinze bolas numeradas com render antisserrilhado.
- Mira por arrasto com ghost ball, rota curta da bola-alvo e desvio da branca; tacos lendários liberam a projeção longa, enquanto os demais mostram apenas o caminho imediato.
- Puxamento contínuo nas bordas, zona ampliada no taco, gesto invertido para cantos e captura segura do mouse no PC.
- Gaveta vertical animada no lado esquerdo mostra as bolas encaçapadas sem cobrir a mesa.
- Áudio com gravações reais licenciadas: tacada captada em Zoom H5, sem camada de rolagem sintetizada ou alteração de pitch; colisões/borracha e caçapa mantêm amostras próprias.
- Regras modulares de Bola 8: lisas/listradas, aviso animado e grupo persistente após a primeira bola válida, faltas, bola 8 e troca de turno.
- Cada nova partida sorteia quem abre; o vencedor posiciona livremente a branca antes da primeira tacada.
- Versus online em Bola 8 com EOS: matchmaking público, sala por código, host autoritativo, snapshots compactos, reconexão e transporte P2P nativo, sem IP ou abertura de porta no roteador.
- IA offline modular com ghost ball, simulação física leve, posição da branca, tabelas, combinações, saídas, defesas, seis dificuldades e sete personalidades.
- Modo História em seis distritos, 60 NPCs, três regras de sinuca alternadas, conversas autorais e desbloqueio somente após vencer todos os rivais do distrito.
- Loja com 65 tacos equipáveis; o mesmo recorte dos atlas aparece na oficina e sobre a mesa.
- Cinco modos extras em duelos por turnos contra NPC sorteado: cada rival agora joga sua resposta, soma pontos conforme dificuldade e pode alcançar a meta antes do jogador.
- Cofre de moedas com quatro consumíveis, preços localizados e fluxo oficial Google Play Billing 9.1; no PC compras e recompensa são identificadas como teste sem cobrança.
- Português, inglês e espanhol; interface responsiva em paisagem.
- Ícone/splash original, animações de impacto/caçapa e efeitos sonoros procedurais originais.

O estado real e as próximas expansões estão em [docs/ROADMAP.md](docs/ROADMAP.md), e as referências de UX estão em [docs/MOBILE_POOL_AUDIT.md](docs/MOBILE_POOL_AUDIT.md).

## Abrir e executar

1. Instale Godot 4.7.1 estável (versão usada na validação) e os templates de exportação Android da mesma versão.
2. Importe `project.godot` no Project Manager.
3. Aguarde a importação do PNG e do CSV de traduções.
4. Execute a cena principal com F6/F5 ou instale no dispositivo usando o preset Android.

No Windows, também é possível dar dois cliques em `JOGAR_NO_PC.bat`; ele usa automaticamente a cópia portátil da Godot incluída na pasta de ferramentas quando disponível.

No Android, as tacadas usam eventos touch. No PC/editor, o botão esquerdo executa a mesma máquina de gestos: arraste a mesa para mirar ou puxe o taco para trás e solte para tacar. O botão `EFEITO / SPIN` fica no canto inferior direito. Na abertura e após uma falta, arraste a branca livremente e solte para confirmar; a mira é liberada imediatamente para tacar. A entrada é processada antes do HUD para que painéis transparentes nunca bloqueiem o gesto.

## Testes

```powershell
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --editor --quit
```

O smoke local em [`tests/run_network_smoke.gd`](tests/run_network_smoke.gd) valida o protocolo compacto. O teste em [`tests/run_online_relay_smoke.gd`](tests/run_online_relay_smoke.gd) cria e remove um lobby EOS real quando as credenciais estão configuradas.

Veja [docs/ANDROID_BUILD.md](docs/ANDROID_BUILD.md) para AAB e assinatura, [docs/MULTIPLAYER_ONLINE.md](docs/MULTIPLAYER_ONLINE.md) para EOS e conexão entre aparelhos, [docs/AI.md](docs/AI.md) para a IA e [docs/MONETIZACAO_ANDROID.md](docs/MONETIZACAO_ANDROID.md) para compras e anúncios reais.
