--
-- TrailMeFollower
--
-- Trail Me registers fmFolgtGerade and fmGetZiel at the vehicles. Without that mod nobody follows.
--
-- OGW
--

TrailMeFollower = {}

TrailMeFollower.MAX_NAME_LENGTH = 16
TrailMeFollower.MAX_LINE_LENGTH = 20


function TrailMeFollower.getIsFollowing(vehicle)
    return vehicle.fmFolgtGerade ~= nil and vehicle:fmFolgtGerade()
end

-- The line may have several followers, the player sits at its front.
local function getLeaderName(vehicle)
    local current = vehicle
    for _ = 1, TrailMeFollower.MAX_LINE_LENGTH do
        current = current.fmGetZiel ~= nil and current:fmGetZiel() or nil
        if current == nil then
            return nil
        end
        if current.getIsControlled ~= nil and current:getIsControlled() then
            return current:getControllerName()
        end
    end
    return nil
end

function TrailMeFollower.getTitle(vehicle)
    local name = vehicle:getName()
    if utf8Strlen(name) > TrailMeFollower.MAX_NAME_LENGTH then
        name = utf8Substr(name, 0, TrailMeFollower.MAX_NAME_LENGTH) .. "."
    end

    local title = string.format("%s %s", name, g_i18n:getText("MHUD_follows"))
    local leaderName = getLeaderName(vehicle)
    if leaderName ~= nil and leaderName ~= "" then
        title = string.format("%s %s", title, leaderName)
    end
    return title
end
