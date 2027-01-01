-- lua5.4 tests/run.lua   (from the repository root)
-- Fakes the FiveM runtime: natives raise on a null player, like the real ones.
local printed, calls = {}, {}
local realPrint = print
function print(s) printed[#printed + 1] = s end
function IsDuplicityVersion() return true end

local function fake(name, result)
    _G[name] = function(player, ...)
        if player == 0 or not player then error('native: Argument at index 0 was null.') end
        calls[#calls + 1] = { name, player, ... }
        return result
    end
end
fake('GetPlayerPed', 1234)
fake('GetPlayerName', 'Lucas')
fake('IsPlayerAceAllowed', true)
fake('GetPlayerRoutingBucket', 5)
fake('DropPlayer')
-- the other natives are missing on purpose: the file must cope with older builds

dofile('safe_natives.lua')

local function eq(a, b, what)
    if a ~= b then error(('%s: expected %s, got %s'):format(what, tostring(b), tostring(a)), 2) end
end

eq(GetPlayerPed(3), 1234, 'valid number')
eq(GetPlayerPed('3'), 1234, 'valid string')
eq(#printed, 0, 'valid calls are silent')
eq(IsPlayerAceAllowed(3, 'command'), true, 'result kept')
eq(calls[#calls][3], 'command', 'extra arguments kept')

for _, bad in ipairs({ 0, false, 0.0 }) do eq(GetPlayerPed(bad), 0, 'bad player') end
eq(GetPlayerPed(nil), 0, 'nil player')
eq(GetPlayerName(0), nil, 'name')
eq(IsPlayerAceAllowed(0, 'command'), false, 'ace')
eq(GetPlayerRoutingBucket(nil), 0, 'bucket')
local before = #calls
DropPlayer(0, 'bye')
eq(#calls, before, 'write skipped')
eq(GetPlayerPing, nil, 'missing native not created')

printed = {}
for _ = 1, 5 do GetPlayerPed(0) end
eq(#printed, 1, 'one message per call site')
local line = debug.getinfo(1, 'l').currentline - 2
assert(printed[1]:find('tests/run.lua:' .. line, 1, true), 'points at the caller: ' .. printed[1])

printed = {}
pcall(GetPlayerPed, 0)
assert(printed[1]:find('tests/run.lua:', 1, true), 'C frames are skipped: ' .. printed[1])

SafeNatives.log = false
printed = {}
GetPlayerPed(0)
eq(#printed, 0, 'silent when log = false')

realPrint('ok')
