-- tests/load_bot.lua
-- Loads the bot's rules and search (pure Lua, no Tabletop Simulator needed) into plain Lua. Used by the bot test
-- suites and the analysis tools:
--   dofile("tests/load_bot.lua")    -- from the repository root
-- The files and their order come from src/Global.-1.lua: its first run of --#include "bot/..." lines (the bots'
-- rules and judgement). A new bot file added there is loaded here too, so the two can't drift apart. The bot files
-- that need TTS (players, play, panel, flags) come later in Global, after other includes, and aren't loaded.
local files, started = {}, false
for line in io.lines("src/Global.-1.lua") do
    local path = line:match('^%-%-#include%s+"([^"]+)"')
    if path then
        if path:match("^bot/") then
            started = true
            files[#files + 1] = path
        elseif started then
            break                                  -- the end of the pure bot block
        end
    end
end
assert(#files > 0, "tests/load_bot.lua: no --#include \"bot/...\" lines found in src/Global.-1.lua")
for _, path in ipairs(files) do dofile("src/" .. path) end
