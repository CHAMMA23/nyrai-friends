local ui = exports.ui

local playerState = LocalPlayer.state
local currentFriends = {}
local pendingNotifications = {}
local function reconcileNotifications(incoming)
    local present = {}
    for _, user in ipairs(incoming or {}) do
        present[user.userId] = true
        if not pendingNotifications[user.userId] then
            ui:addIncomingFriendRequest(user)
        end
    end
    for id in pairs(pendingNotifications) do
        if not present[id] then
            ui:removeIncomingFriendRequest(id)
        end
    end
    pendingNotifications = present
end
local function removeCachedFriend(id)
    for index = #currentFriends, 1, -1 do
        if currentFriends[index].userId == id then
            table.remove(currentFriends, index)
        end
    end
end
local function acceptCachedFriend(data)
    removeCachedFriend(data.userId)
    currentFriends[#currentFriends + 1] = data
    ui:removeIncomingFriendRequest(data.userId)
    ui:removeOutgoingFriendRequest(data.userId)
    pendingNotifications[data.userId] = nil
    ui:setFriends(currentFriends)
end
local FRIEND_PRESENCE_REFRESH_INTERVAL_MSEC = 10000

local function fetchInitialData()
    TriggerServerEvent('ranked:server:fetchInitialData')
end

local function refreshFriendsPresence()
    local presenceUpdates = lib.callback.await('ranked:server:getFriendsPresence', false)
    if not presenceUpdates or #presenceUpdates == 0 then
        return
    end

    local byId, artworkChanged = {}, false
    for _, friend in ipairs(currentFriends) do
        byId[friend.userId] = friend
    end
    for _, update in ipairs(presenceUpdates) do
        local friend = byId[update.userId]
        if friend then
            friend.isOnline, friend.activity, friend.presence =
                update.isOnline, update.activity, update.presence
            if update.avatar and update.avatar ~= friend.avatar then
                friend.avatar, artworkChanged = update.avatar, true
            end
            if update.username and update.username ~= friend.username then
                friend.username, artworkChanged = update.username, true
            end
        end
    end
    if artworkChanged then
        ui:setFriends(currentFriends)
    end
    ui:updateFriendsPresence(presenceUpdates)
end

---@param data table
RegisterNetEvent('ranked:setInitialData', function(data, cacheOnly)
    currentFriends = data.friends or {}
    ui:setRankedPresenceStatus(data.presenceStatus or 'online')
    reconcileNotifications(data.incoming)
    if cacheOnly then
        return
    end
    ui:setFriends(currentFriends)
    ui:setIncomingFriendRequests(data.incoming)
    ui:setOutgoingFriendRequests(data.outgoing)
    ui:setBlockedUsers(data.blocked)
    ui:setRecentlyPlayed(data.recents)
    ui:setRankedPresenceStatus(data.presenceStatus or 'online')
end)

---@param data FriendData
RegisterNetEvent('ranked:addOutgoingFriendRequest', function(data)
    ui:addOutgoingFriendRequest(data)
end)

---@param data FriendData
RegisterNetEvent('ranked:addIncomingFriendRequest', function(data)
    if pendingNotifications[data.userId] then
        return
    end
    pendingNotifications[data.userId] = true
    ui:addIncomingFriendRequest(data)
end)

---@param data table
RegisterNetEvent('ranked:setOutboundFriendAccepted', function(data)
    acceptCachedFriend(data)
    ui:notify({ type = 'success', text = data.username .. ' accepted your friend request' })
    ui:addRankedNotification({
        id = 'friend_accepted:' .. data.userId,
        userId = data.userId,
        username = data.username,
        avatar = data.avatar,
        message = 'Accepted your friend request',
    })
end)

---@param data table
RegisterNetEvent('ranked:setInboundFriendAccepted', function(data)
    acceptCachedFriend(data)
end)

---@param userId number
RegisterNetEvent('ranked:removeOutgoingFriendRequest', function(userId)
    ui:removeOutgoingFriendRequest(userId)
end)

---@param userId number
RegisterNetEvent('ranked:removeIncomingFriendRequest', function(userId)
    pendingNotifications[userId] = nil
    ui:removeIncomingFriendRequest(userId)
end)

---@param userId number
RegisterNetEvent('ranked:removeFriend', function(userId)
    removeCachedFriend(userId)
    ui:removeFriend(userId)
end)

---@param userId number
RegisterNetEvent('ranked:setFriendOffline', function(userId)
    ui:setFriendOffline(userId)
end)

---@param userId number
RegisterNetEvent('ranked:setFriendOnline', function(userId)
    ui:setFriendOnline(userId)
end)

---@param data table
RegisterNetEvent('ranked:blockedByUser', function(data)
    removeCachedFriend(data)
    pendingNotifications[data] = nil
    ui:blockedByUser(data)
end)

---@param userId number
---@param status boolean
RegisterNetEvent('ranked:setFriendInviteStatus', function(userId, status)
    ui:setFriendInviteStatus({ userId = userId, status = status })
end)

CreateThread(function()
    while not playerState.uisReady do
        Wait(100)
    end

    while not playerState.isLoaded do
        Wait(100)
    end

    fetchInitialData()

    while true do
        Wait(FRIEND_PRESENCE_REFRESH_INTERVAL_MSEC)

        if exports.ui:isRankedMenuVisible() then
            refreshFriendsPresence()
        end
    end
end)

AddEventHandler('onClientResourceStart', function(resourceName)
    if resourceName ~= 'ui' then
        return
    end

    CreateThread(function()
        pendingNotifications = {}
        while not playerState.uisReady do
            Wait(100)
        end

        while not playerState.isLoaded do
            Wait(100)
        end

        fetchInitialData()
    end)
end)
