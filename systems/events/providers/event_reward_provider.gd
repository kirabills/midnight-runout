class_name EventRewardProvider
extends RefCounted
## Contrato de entrega/validação. O provider local concede imediatamente;
## um provider remoto futuro poderá retornar uma operação validada pelo servidor.

func grant(_reward: EventReward, _event_id: String, _progress: Dictionary, _operation_id: String) -> Dictionary:
	return {"ok":false, "reason":"abstract_provider"}
