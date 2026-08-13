# Física

A simulação usa coordenadas lógicas de 1000 × 500 e raio de bola 12. O acumulador executa passos de 1/120 s, independentemente do frame gráfico. Cada passo escolhe de 1 a 8 substeps conforme a velocidade máxima, reduzindo atravessamento.

Colisões bola-bola usam impulso normal de massas iguais, correção de penetração e restituição configurável. Tabelas aplicam restituição própria e pequena influência do side spin. Atrito é desaceleração linear, com limiar explícito de repouso. Topspin/backspin alteram a velocidade longitudinal enquanto o vetor de spin decai.

Os perfis em `PhysicsProfile` são Arcade, Equilibrado (padrão) e Realista. Para ajustar a sensação, altere primeiro `cloth_deceleration`, `ball_restitution`, `cushion_restitution` e `sleep_speed`, executando os testes após cada mudança.

## Resposta aprimorada da mesa

- Impulso normal com restituição, correção de penetração e pequena troca tangencial ligada ao efeito.
- Perda de spin lateral após contato com a borracha e áudio dimensionado pela velocidade do impacto.
- Zona de captura suave nas bocas das caçapas para reproduzir a queda de bolas que tangenciam a entrada.
- As quatro caçapas de canto usam boca interna de 49 unidades e captura de 22,5; as laterais permanecem em 21,5. A diferença pequena deixa as quinas mais próximas da leitura visual do 8 Ball Pool sem transformar as caçapas centrais.
- Rotação visual acumulada pela distância percorrida, anéis de impacto e animação de queda sem alterar o estado determinístico.
