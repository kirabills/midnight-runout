import re
with open(r'c:\Users\Alexandre-PC\Documents\pool\gameplay\physics\pool_simulation.gd', 'r', encoding='utf-8') as f:
    content = f.read()

replacements = [
    ('func _is_local_turn() -> bool:\n\tif game_mode == &"mode_61":\n\t\treturn point_rules.current_player == local_player\n\treturn rules.current_player == local_player',
     'func _get_current_player() -> int:\n\tif game_mode == &"mode_61":\n\t\treturn point_rules.current_player\n\tif game_mode == &"nine_ball":\n\t\treturn nine_rules.current_player\n\treturn rules.current_player\n\nfunc _is_local_turn() -> bool:\n\treturn _get_current_player() == local_player'),
    ('"current_player": point_rules.current_player if game_mode == &"mode_61" else rules.current_player,',
     '"current_player": _get_current_player(),'),
    ('rules.current_player = clampi(int(state.get("current_player", 0)), 0, 1)',
     'var synced_player := clampi(int(state.get("current_player", 0)), 0, 1)\n\trules.current_player = synced_player\n\tnine_rules.current_player = synced_player\n\tpoint_rules.current_player = synced_player'),
    ('turn_changed.emit(rules.current_player, rules.group_label(rules.current_player))',
     'turn_changed.emit(_get_current_player(), rules.group_label(_get_current_player()) if game_mode == &"eight_ball" else &"group_open")'),
    ('if rules.current_player == 0:',
     'if _get_current_player() == 0:'),
    ('var shooter := rules.current_player',
     'var shooter := _get_current_player()'),
    ('rules.current_player != 1',
     '_get_current_player() != 1'),
    ('"current_player": rules.current_player,',
     '"current_player": _get_current_player(),')
]

for old, new in replacements:
    content = content.replace(old, new)

with open(r'c:\Users\Alexandre-PC\Documents\pool\gameplay\physics\pool_simulation.gd', 'w', encoding='utf-8') as f:
    f.write(content)
print('Done.')
