# Build Android

## Requisitos

- Godot 4.7.1 estável e templates de exportação da mesma versão.
- OpenJDK 17 e Android SDK configurados em `Editor Settings > Export > Android`.
- Android 8 (API 26) ou superior. O preset inclui ARMv7 e ARM64, modo imersivo e paisagem.
- O preset já habilita `INTERNET`, estado da rede/Wi-Fi e multicast Wi-Fi para ENet e descoberta UPnP. São permissões normais do Android e não abrem diálogo em tempo de execução.

## APK de teste

Conecte um aparelho com depuração USB ou exporte pelo menu `Project > Export > Android > Export Project`. Pela linha de comando:

```powershell
godot --headless --path . --export-debug Android build/android/midnight-runout.apk
```

## Keystore e AAB

Crie a chave fora do repositório e guarde-a com backup:

```powershell
keytool -v -genkey -keystore midnight-runout-release.keystore -alias midnightrunout -keyalg RSA -validity 10000
```

No preset Android, selecione o keystore, alias e senhas; altere `Export Format` para AAB e exporte uma build Release. Nunca versione a chave ou as senhas. Antes da Play Store, aumente `version/code` e `version/name` em `export_presets.cfg`.

## Ciclo de vida

O save é executado em pausa do aplicativo e no pedido de fechamento. O botão Voltar fecha modal, abre pausa durante partida ou confirma saída no menu. Em uma partida online, voltar à tela inicial encerra o peer e remove o encaminhamento UPnP criado pelo jogo.
