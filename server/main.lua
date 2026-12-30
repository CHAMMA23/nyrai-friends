-- NYRA-I friends: thin server surface; the friends data itself lives in the ranked resource.
local core = exports.core
local Guard = require '@core.modules.guard'

local ACTIVITY = {
    ranked = { title = 'In Lobby', image = 'spawn.webp' },
    hopouts = { title = 'In Hopouts', image = 'spawn.webp' },
    gamemodes = { title = 'In Game Modes', image = 'spawn.webp' },
    aimtraining = { title = 'Aim Training', image = 'spawn.webp' },
    sns = { title = 'Shooting & Scenes', image = 'spawn.webp' },
    wars = { title = 'In a War', image = 'spawn.webp' },
    lobby = { title = 'In a Custom Lobby', image = 'spawn.webp' },
}

local function selfPresence(src)
    local player = core:GetPlayer(src)
    if not player then return {} end
    local entry = ACTIVITY[Player(src).state.activityOwner] or { title = 'Free Roam', image = 'spawn.webp' }
    local status = player.metadata and player.metadata.presence or 'online'
    local subtitle = status == 'dnd' and 'Do not disturb' or (status == 'invisible' and 'Invisible' or 'Online')
    return { title = entry.title, subtitle = subtitle, image = entry.image, status = status }
end

lib.callback.register('friends:server:selfPresence', function(source)
    if not Guard.rateLimit(source, 'selfPresence', 5, 5000) then return {} end
    return selfPresence(source)
end)

lib.callback.register('friends:server:getFriendsList', function(source)
    if not Guard.rateLimit(source, 'friendsList', 3, 5000) then return {} end
    local player = core:GetPlayer(source)
    if not player or GetResourceState('ranked') ~= 'started' then return {} end
    local ok, data = pcall(function() return exports.ranked:GetFriendsData(player.identifier) end)
    return ok and type(data) == 'table' and data.friends or {}
end)

exports('GetSelfPresence', selfPresence)
