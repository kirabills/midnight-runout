class_name CloudStoragePlatformPolicy
extends RefCounted

## Politica explicita para as transferencias nativas do save da conta.

static func native_transfers_supported(platform_name: String = OS.get_name()) -> bool:
	# Os binarios Android incluidos no projeto ja contem a correcao de ciclo de
	# vida registrada em native/eosg_android_player_data_storage_lifetime.patch.
	# Nao bloquear o Android aqui: ele precisa publicar o save para o PC.
	return not platform_name.strip_edges().is_empty()
