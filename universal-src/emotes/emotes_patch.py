# Ports the universal-8 "Emotes beside Roblox's wheel" panel into a script that embeds the
# Universal core (the standalone Universal, EM, AA, Bey Rivals, T21, core.lua, core.tmpl.lua).
# Every replacement is anchored on text that must occur exactly the expected number of times.
# Usage: python -I emotes_patch.py <file> <old VERSION> <new VERSION> [defaults_count] [--core-only]
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
def _read(name):
    return open(os.path.join(HERE, name), encoding='utf8', newline='').read().replace('\r\n', '\n')
DEFAULTS_LINES = ('\tUWheelExtra = true, K_UWheelExtra = "None", P_UWheelExtra = false, UEmoteAuto = true, UEmoteCols = 3, UEmoteTile = 72,\n'
                  '\tUEmoteSide = "Right", UEmoteNames = true, UEmoteList = "[]", UEmoteFavs = "[]", UEmoteKeys = "{}",\n')
TOGGLE_LINE = '\t{ key = "UWheelExtra", name = "Extra emotes beside the wheel", page = "Emotes" },\n'
def apply_emotes(s, old_version=None, new_version=None, defaults_count=1, core_only=False):
    def rep(a, b, n=1):
        nonlocal s
        assert s.count(a) == n, (a[:70], s.count(a), n)
        s = s.replace(a, b)
    if not core_only:  # the template gets DEFAULTS and TOGGLES from gen.py instead
        anchor = 'UBindsRev = 1, UMoveRev = 1,\n' if 'UBindsRev = 1, UMoveRev = 1,\n' in s else 'UBindsRev = 1,\n'
        rep(anchor, anchor + DEFAULTS_LINES, defaults_count)
        tool = '\t{ key = "UEspTool", name = "Tool ESP", page = "World" },\n'
        rep(tool, tool + TOGGLE_LINE)
    rep('if key:sub(1, 2) ~= "P_" and key ~= "MenuSet" and key ~= "UBinds" and key ~= "UBindsRev" then',
        'if key:sub(1, 2) ~= "P_" and key:sub(1, 6) ~= "UEmote" and key ~= "MenuSet" and key ~= "UBinds" and key ~= "UBindsRev" then')
    rep('\tlocal stepCount = 0\n', _read('emotes_file.lua') + '\tlocal stepCount = 0\n')
    pin = '\t\t\t\t\twritefile(PIN_FILE, pins)\n\t\t\t\tend\n\t\t\tend)\n\t\tend\n'
    rep(pin + '\tend\n', pin + _read('emotes_write.lua') + '\tend\n')
    rep('local PANIC_KEEPS = { UAntiAfk = true, UEspChams = true,',
        'local PANIC_KEEPS = { UAntiAfk = true, UWheelExtra = true, UEspChams = true,')
    rep('\n\tdo\n\t\tlocal page = UI.makePage("Keybinds"',
        '\n\n' + _read('emotes_block.lua') + '\tdo\n\t\tlocal page = UI.makePage("Keybinds"')
    rep('\t\tholder:Destroy()\n\t\tmeter:Destroy()\n',
        '\t\tif U.emotesGui then\n\t\t\tU.emotesGui:Destroy()\n\t\tend\n\t\tholder:Destroy()\n\t\tmeter:Destroy()\n')
    if old_version:
        rep('VERSION = "%s"' % old_version, 'VERSION = "%s"' % new_version)
    return s
if __name__ == '__main__':
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    path, old, new = args[0], args[1], args[2]
    count = int(args[3]) if len(args) > 3 else 1
    raw = open(path, 'rb').read()
    crlf = b'\r\n' in raw
    text = raw.decode('utf8').replace('\r\n', '\n')
    backup = path + '.' + (old if old != '-' else 'pre-emotes') + '.bak'
    if not os.path.exists(backup):
        open(backup, 'wb').write(raw)
    out = apply_emotes(text, None if old == '-' else old, new, count, '--core-only' in sys.argv)
    open(path, 'wb').write(out.encode('utf8'))
    print('patched', path, '(%s -> %s, input was %s, written LF, backup %s)' % (old, new, 'CRLF' if crlf else 'LF', os.path.basename(backup)))
