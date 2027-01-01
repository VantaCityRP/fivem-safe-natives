fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'safe-natives'
author 'Vanta City'
description 'Stops server scripts from crashing when a native is called without a player, and names the caller'
version '1.0.0'

-- Nothing runs here. Other resources load the file with '@safe-natives/safe_natives.lua'.
files { 'safe_natives.lua' }
