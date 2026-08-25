# Build Android

## Requisitos

- Godot 4.7.1 estável e templates de exportação da mesma versão.
- OpenJDK 17 e Android SDK configurados em `Editor Settings > Export > Android`.
- Android com API 24 ou superior. O preset usa somente ARM64, modo imersivo e paisagem para evitar binários desnecessários.
- O preset habilita `INTERNET`, `ACCESS_NETWORK_STATE` e `ACCESS_WIFI_STATE` para EOS. Os jogadores fazem somente conexões de saída; não há UPnP ou porta de roteador para configurar.
- Depois de instalar/reinstalar o template Gradle, execute `tools/configure_eos_android.ps1`. Ele adiciona o AAR EOS, desugaring, dependências AndroidX e inicialização de `EOSSDK`.

## Build de teste

Conecte um aparelho com depuração USB ou exporte pelo menu `Project > Export > Android > Export Project`. Pela linha de comando:

```powershell
godot --headless --path . --export-debug Android build/android/midnight-runout-debug.aab
```

## Keystore e AAB

Crie a chave fora do repositório e guarde-a com backup:

```powershell
keytool -v -genkey -keystore midnight-runout-release.keystore -alias midnightrunout -keyalg RSA -validity 10000
```

No preset Android, selecione o keystore, alias e senhas e exporte uma build Release; o formato já é AAB. Nunca versione a chave ou as senhas. Antes da Play Store, aumente `version/code` e `version/name` em `export_presets.cfg`.

## Ciclo de vida

O save é executado em pausa do aplicativo e no pedido de fechamento. O botão Voltar fecha modal, abre pausa durante partida ou confirma saída no menu. Em uma partida online, voltar à tela inicial sai e libera o lobby EOS.
