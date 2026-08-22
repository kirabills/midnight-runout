# Compras reais no Android — Google Play Billing

O jogo não possui mais compra simulada. No editor, no Windows ou em um APK que não esteja associado ao aplicativo da Play Console, os botões permanecem desabilitados e nenhuma moeda é concedida. A cobrança é aberta exclusivamente pela interface oficial da Google Play.

## O que já está configurado no projeto

- Pacote imutável: `com.midnightrunout.pool`.
- Plugin oficial `GodotGooglePlayBilling 3.3.0`.
- Google Play Billing Library `9.1.0`.
- Exportação Android com Gradle e permissão de internet.
- Formato de publicação AAB.
- Consulta de catálogo e preços localizados na Google Play.
- Tratamento de compras `PENDING` e `PURCHASED`.
- Entrega idempotente: um `purchaseToken` nunca concede moedas duas vezes.
- Consumo automático depois da entrega, permitindo comprar novamente o mesmo pacote.
- Consulta de compras não consumidas ao iniciar, reconectar e voltar ao aplicativo.
- Botão `RESTAURAR COMPRAS PENDENTES`.
- Identificador de perfil aleatório e ofuscado, sem e-mail ou dado pessoal.

## Produtos que devem ser criados na Play Console

Crie quatro produtos do tipo **produto único / one-time product**. Os IDs precisam ser exatamente estes e não poderão ser renomeados depois:

| ID na Play Console | Conteúdo entregue | Preço inicial sugerido no Brasil |
|---|---:|---:|
| `coins_5000` | 5.000 moedas | R$ 4,90 |
| `coins_15000` | 15.000 moedas | R$ 10,90 |
| `coins_50000` | 50.000 moedas | R$ 21,90 |
| `coins_150000` | 150.000 moedas | R$ 42,90 |

O preço exibido no jogo nunca é fixado pelo código: ele vem da Play Console já convertido e formatado para o país da conta. Os valores acima são apenas a configuração inicial recomendada.

Em cada produto:

1. Defina nome e descrição para todos os idiomas publicados.
2. Crie uma opção de compra única.
3. Defina os países, preços e impostos.
4. Ative a opção de compra e o produto.

Não configure esses pacotes como assinatura nem como produto não consumível.

## Configuração obrigatória da conta Google Play

1. Crie o aplicativo na Play Console usando `com.midnightrunout.pool`.
2. Conclua o perfil de pagamentos/conta de comerciante para receber pagamentos.
3. Preencha classificação indicativa, segurança de dados, política de privacidade, conteúdo do app e países de distribuição.
4. Ative o Play App Signing.
5. Gere e proteja uma chave de upload/release. Nunca salve a chave ou senhas dentro deste repositório.
6. Exporte um AAB assinado e envie primeiro para a faixa de teste interno.
7. Só depois que o primeiro AAB estiver processado, crie/ative os quatro produtos ou confirme que eles estão associados a esse aplicativo.

Compras não funcionam de forma confiável em um APK instalado diretamente. O aplicativo deve ser instalado pelo link da faixa interna, fechada, aberta ou de produção da Google Play e a conta do aparelho precisa ter acesso à faixa.

## Assinatura e exportação

Gere uma chave fora do projeto:

```powershell
keytool -v -genkey -keystore midnight-runout-upload.keystore -alias midnightrunout -keyalg RSA -validity 10000
```

Configure no Godot em `Projeto > Exportar > Android > Keystore > Release`, ou use variáveis de ambiente no computador de build:

```text
GODOT_ANDROID_KEYSTORE_RELEASE_PATH
GODOT_ANDROID_KEYSTORE_RELEASE_USER
GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
```

O caminho do AAB está configurado como:

```text
build/android/midnight-runout.aab
```

Exporte com **Export With Debug desmarcado**. Antes de cada envio à Play Console, aumente `version/code`; a versão atual do preset é código `2`, nome `0.2.0`.

## Validação na faixa interna

A Play Console exige uma versão distribuída por uma faixa para vincular corretamente catálogo, assinatura e conta compradora.

1. Crie uma versão de teste interno e envie o AAB assinado.
2. Adicione os e-mails dos testadores à faixa.
3. Em `Configurações > Teste de licença`, adicione as contas que usarão os meios de pagamento de teste da própria Google.
4. No aparelho, abra o link da faixa e instale pela Play Store com a mesma conta autorizada.
5. Confirme que a loja mostra o preço localizado, não `GOOGLE PLAY` nem `CARREGANDO PREÇO`.
6. Compre cada pacote e verifique saldo, nova compra do mesmo pacote, cancelamento e pagamento pendente.
7. Feche o aplicativo durante uma compra e reabra; a consulta de compras pendentes deve concluir a entrega sem duplicar moedas.
8. Para comprovar uma cobrança monetária real antes da produção, use uma conta que não esteja cadastrada como testadora de licença. Essa conta será efetivamente cobrada e a compra deverá ser reembolsada pela Play Console se for apenas uma verificação operacional.

Os botões do próprio jogo não têm modo de teste. O único teste sem cobrança é o ambiente oficial de licença da Google Play.

## Fluxo implementado

1. O jogo conecta um único `BillingClient` ao abrir.
2. Consulta os quatro produtos `INAPP` e as compras não consumidas.
3. O botão só é habilitado depois que a Google Play devolve o produto e o preço.
4. A Google Play abre sua própria tela segura de pagamento.
5. `PENDING` informa o jogador, mas não entrega moedas.
6. `PURCHASED` entrega as moedas uma única vez usando o `purchaseToken` como chave.
7. O jogo solicita o consumo à Google Play, permitindo nova compra do mesmo pacote.
8. Se consumo ou conexão falhar, o token reaparece na consulta seguinte; a idempotência impede crédito duplicado.

## Segurança para lançamento comercial

Esta implementação realiza compras reais e usa a confirmação retornada pelo Google Play Billing no dispositivo. Como a economia e o save do jogo são locais, um aparelho modificado ainda pode adulterar o saldo sem realizar compra.

Para proteção comercial forte, mova saldo e validação para um backend autenticado:

1. Envie `productId`, `purchaseToken` e o ID da conta autenticada ao servidor.
2. Grave cada token como chave única e recuse repetição.
3. Consulte `Purchases.products:get` na Google Play Developer API.
4. Confirme pacote `com.midnightrunout.pool`, produto esperado e estado `PURCHASED`.
5. Credite o saldo em uma transação atômica no servidor.
6. Consuma com `Purchases.products:consume` no servidor.
7. Use Real-time Developer Notifications e a Voided Purchases API para reconciliação e estornos.

Nunca coloque o JSON da conta de serviço Google, chave privada, senha do keystore ou credencial do backend dentro do jogo. Um segredo embarcado no APK/AAB pode ser extraído.

Referências oficiais:

- [Integração do Google Play Billing](https://developer.android.com/google/play/billing/integrate)
- [Proteção contra fraude e verificação no servidor](https://developer.android.com/google/play/billing/security)
- [Plugin oficial GodotGooglePlayBilling](https://github.com/godot-sdk-integrations/godot-google-play-billing)
- [Exportação Android no Godot 4.7](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_android.html)
- [Teste de faturamento com licenciamento](https://support.google.com/googleplay/android-developer/answer/6062777)
