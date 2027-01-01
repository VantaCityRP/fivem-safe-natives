# fivem-safe-natives

One server-side Lua file that fixes this error, and tells you where it comes from:

```
SCRIPT ERROR: native 000000006e31e993: Argument at index 0 was null.
```

`6e31e993` is `GetPlayerPed`. FiveM turns `nil`, `false` and `0` into a null pointer when a native expects a player, so `GetPlayerPed(0)` throws. The rest of the event handler never runs, and the message names neither the file nor the line.

With this file loaded, the call returns `0` and the console shows:

```
[safe-natives] GetPlayerPed(0) called without a player at @demo/sv.lua:2
    called from @demo/sv.lua:6
```

Each call site is reported once, so a loop will not flood the console.

## Where the 0 usually comes from

- `GetPlayerServerId(killer)` on the client when nobody killed the player (fall, drowning). It returns `0`, and the death event sends it to the server.
- `GetPlayerServerId(closestPlayer)` when nobody is nearby.
- A command run from the server console, where `source` is `0`.

We found the first one on our own server: every death without a killer was missing from our logs.

## Install

1. Put the `fivem-safe-natives` folder in `resources` and rename it `safe-natives`.
2. In `server.cfg`, start it before your own resources:

   ```
   ensure safe-natives
   ```

3. In the `fxmanifest.lua` of each resource you want to protect, add it as the **first** server script:

   ```lua
   server_scripts {
       '@safe-natives/safe_natives.lua',
       'server/*.lua',
   }
   ```

Each resource has its own Lua environment, so starting `safe-natives` alone protects nothing: step 3 is required. You can also copy `safe_natives.lua` into a resource and load it from there.

## What it covers

| Without a player | Natives |
| --- | --- |
| returns `0` | `GetPlayerPed`, `GetPlayerPing`, `GetPlayerRoutingBucket`, `GetNumPlayerIdentifiers`, `GetNumPlayerTokens` |
| returns `false` | `DoesPlayerExist`, `IsPlayerAceAllowed`, `GetPlayerInvincible` |
| returns `nil` | `GetPlayerName`, `GetPlayerEndpoint`, `GetPlayerGuid`, `GetPlayerIdentifier`, `GetPlayerIdentifierByType`, `GetPlayerToken` |
| returns `{}` | `GetPlayerIdentifiers`, `GetPlayerTokens` |
| does nothing | `DropPlayer`, `TempBanPlayer`, `SetPlayerRoutingBucket`, `SetPlayerCullingRadius`, `SetPlayerControl`, `SetPlayerInvincible`, `SetPlayerModel` |

These are the values FiveM already returns for a player who is not connected. Calls with a real player go straight to the native.

To silence the messages, set `SafeNatives.log = false` in a server script loaded after this one.

## What it does not do

- **It does not fix the bug in your script.** It keeps the handler alive and shows you the line to fix.
- **Entity natives are left alone on purpose.** `GetEntityCoords(0)` still throws. If it returned `vector3(0, 0, 0)`, a check like `#(a - b) < 5.0` between two missing players would pass.
- `return GetPlayerPed(x)` is a Lua tail call, which drops the current line from the stack. The line reported is then the one that called your function.
- Lua only, server side only.

## Tests

```
lua5.4 tests/run.lua
```

## License

MIT
