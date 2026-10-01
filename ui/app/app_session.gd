class_name AppSession
extends RefCounted
## Estado efêmero da UI. Não serializa nem altera saves, regras ou rede.

var screen: StringName = &"splash"
var rendered_screen: StringName = &""
var transition_revision: int = 0
var scroll_restore_revision: int = 0
var modal_layout_revision: int = 0
var scroll_positions: Dictionary[StringName, Array] = {}
