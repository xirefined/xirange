-- Writes the "Every setting by name" table of docs/commands.md from the addon's own settings list
-- (addon/xirange/xr_settings.lua), so the table can't drift from the code. Only the lines between its two markers are
-- written; the rest of the file is the docs' own. Run from tools/ with LuaJIT (on Windows: wsl -e luajit
-- gen_commands.lua), after changing a setting. `luajit gen_commands.lua check` writes nothing: it exits 1 if the table
-- is not what it would write (tools/docscheck.py runs it).
package.path = '../addon/xirange/?.lua;' .. package.path
local S = require 'xr_settings'

local START, STOP = '<!-- settings: made by tools/gen_commands.lua from xr_settings.lua; edit it there -->', '<!-- /settings -->'

local rows = { START, '', '| Name | Takes | Default | What it does |', '|---|---|---|---|' }
for _, e in ipairs(S.list) do
    if (e.band == nil) then
        local name = ('`%s`'):format(e.key)
        if (e.hosts ~= nil and e.hosts.windower and not e.hosts.ashita) then name = name .. ' (Windower only)'; end
        if (e.hosts ~= nil and e.hosts.ashita and not e.hosts.windower) then name = name .. ' (Ashita only)'; end
        rows[#rows + 1] = ('| %s | %s | %s | %s |'):format(name, S.takes(e):gsub('|', '\\|'), S.show(e, e.default), e.help)
    end
end
-- the twelve ranged bands, one row (their defaults are DistancePlus's, per weapon)
local band
for _, e in ipairs(S.list) do if (e.band ~= nil) then band = e; break; end end
if (band ~= nil) then
    rows[#rows + 1] = ('| `bow.true_lo`, `bow.true_hi`, `bow.sq_lo`, `bow.sq_hi`, and the same for `xbow.` and `gun.` | %s | '
                       .. "DistancePlus's | the True Shot and Square Shot bands, in yalms before both sizes are added; each stops "
                       .. 'at its other end |'):format(S.takes(band))
end
rows[#rows + 1] = ''
rows[#rows + 1] = STOP
local made = table.concat(rows, '\n')

local f = assert(io.open('../docs/commands.md', 'rb'))
local text = f:read('*a'):gsub('\r\n', '\n')
f:close()
local a = text:find(START, 1, true)
local b = text:find(STOP, 1, true)
if (a == nil or b == nil) then print('docs/commands.md has no settings markers'); os.exit(1); end
local new = text:sub(1, a - 1) .. made .. text:sub(b + #STOP)
if (arg[1] == 'check') then
    if (new ~= text) then print('docs/commands.md\'s settings table differs from what gen_commands.lua makes: run it'); os.exit(1); end
    print('docs/commands.md\'s settings table is as the code makes it'); os.exit(0)
end
local o = assert(io.open('../docs/commands.md', 'wb'))
o:write(new)
o:close()
print(('docs/commands.md: %d settings'):format(#S.list))
