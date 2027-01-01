-- fivem-safe-natives (server side)
-- https://github.com/VantaCityRP/fivem-safe-natives  |  MIT
--
-- FiveM turns nil, false and 0 into a null pointer when a native expects a player source:
--   SCRIPT ERROR: native 000000006e31e993: Argument at index 0 was null.
-- The handler dies there, and the message does not say which script is at fault.
--
-- This file answers those calls itself and prints the file and line of the caller, once per call site.
-- Load it before your own server scripts. Valid calls go straight to the native.

if not IsDuplicityVersion() then return end
if SafeNatives then return end -- already loaded in this resource

SafeNatives = {
    log = true, -- set to false to stay silent
}

-- Value returned when there is no player: the one FiveM already gives for a player who is not connected.
local READ = {
    GetPlayerPed = 0,
    GetPlayerPing = 0,
    GetPlayerRoutingBucket = 0,
    GetNumPlayerIdentifiers = 0, -- also covers GetPlayerIdentifiers (returns {})
    GetNumPlayerTokens = 0,      -- also covers GetPlayerTokens (returns {})
    DoesPlayerExist = false,
    IsPlayerAceAllowed = false,
    GetPlayerInvincible = false,
}

-- Same, but the answer is nil.
local READ_NIL = {
    'GetPlayerName',
    'GetPlayerEndpoint',
    'GetPlayerGuid',
    'GetPlayerIdentifier',
    'GetPlayerIdentifierByType',
    'GetPlayerToken',
}

-- Natives that act on a player: without a player, the call is skipped.
local WRITE = {
    'DropPlayer',
    'TempBanPlayer',
    'SetPlayerRoutingBucket',
    'SetPlayerCullingRadius',
    'SetPlayerControl',
    'SetPlayerInvincible',
    'SetPlayerModel',
}

local seen = {}

local function describe(value)
    return value == nil and 'nil' or tostring(value)
end

-- Script files and lines that led to the call, closest first.
-- C frames and the FiveM scheduler are left out: they are never the culprit.
local function callers()
    local list = {}
    local level = 4 -- skip callers(), report() and the wrapper
    while #list < 5 do
        local info = debug.getinfo(level, 'Sl')
        if not info then break end
        if info.what ~= 'C' and info.currentline > 0 and not info.source:find('citizen:/', 1, true) then
            list[#list + 1] = ('%s:%d'):format(info.short_src, info.currentline)
        end
        level = level + 1
    end
    return list
end

local function report(name, value)
    if not SafeNatives.log then return end
    local list = callers()
    local where = table.remove(list, 1) or 'unknown location'
    local key = name .. where
    if seen[key] then return end
    seen[key] = true
    local message = ('^3[safe-natives] %s(%s) called without a player at %s^7'):format(name, describe(value), where)
    if #list > 0 then message = message .. '\n    called from ' .. table.concat(list, ', ') end
    print(message)
end

local function guard(name, fallback)
    local native = _G[name]
    if not native then return end -- not available on this server build
    _G[name] = function(player, ...)
        if player and player ~= 0 then
            return native(player, ...)
        end
        report(name, player)
        return fallback
    end
end

for name, fallback in pairs(READ) do guard(name, fallback) end
for _, name in ipairs(READ_NIL) do guard(name, nil) end
for _, name in ipairs(WRITE) do guard(name, nil) end
