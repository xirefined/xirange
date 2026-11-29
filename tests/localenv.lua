-- This PC's own paths, from local.env at the repository's root (untracked; copy local.env.example). Only GAME is read:
-- the game's FINAL FANTASY XI folder as WSL sees it, ending in /. Without it the tests that read the game's files are
-- skipped, and this says so once.
local M = {}
local f = io.open('../local.env', 'r')
if f then
    for line in f:lines() do
        local k, v = line:match('^%s*([%w_]+)%s*=%s*(.-)%s*$')
        if k == 'GAME' and v ~= '' then M.GAME = v:match('[/\\]$') and v or (v .. '/') end
    end
    f:close()
end
if M.GAME == nil and not _G.__xr_localenv_said then
    _G.__xr_localenv_said = true
    io.write('(no GAME in local.env: the tests that read the game\'s files are skipped; see local.env.example)\n')
end
M.GAME = M.GAME or '/nonexistent/'
return M
