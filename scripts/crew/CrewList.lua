--
-- CrewList
--
-- Finds the vehicles the farm is working with: driven by players, by helpers or following someone. One
-- vehicle is read per frame, the finished list replaces the old one at once.
--
-- OGW
--

CrewList = {}

CrewList.SCAN_INTERVAL = 500
CrewList.DISTANCE_STEP = 10

local ORDER_MATE, ORDER_HELPER, ORDER_FOLLOWER, ORDER_TEST = 1, 2, 3, 4

CrewList.isTestMode = false
CrewList.entries = {}
-- Changes with every new list, so the display knows when to lay out again.
CrewList.revision = 0
CrewList.time = 0
CrewList.timer = CrewList.SCAN_INTERVAL
CrewList.pending = {}
CrewList.queue = {}
CrewList.queueIndex = 1


function CrewList.restart()
    CrewList.pending = {}
    CrewList.queue = {}
    CrewList.queueIndex = 1
    CrewList.timer = CrewList.SCAN_INTERVAL
end

function CrewList.reset()
    CrewList.isTestMode = false
    CrewList.entries = {}
    CrewList.restart()
    FillForecast.reset()
end

local function getHelperTitle(vehicle)
    local title = g_i18n:getText("MHUD_helper")
    local helper = vehicle:getCurrentHelper()
    if helper ~= nil and helper.title ~= nil and helper.title ~= "" then
        title = string.format("%s %s", title, helper.title)
    end
    return title
end

--- Returns position in the list and title, or nil when the vehicle does not belong there.
local function classify(vehicle, farmId)
    local isOwned = vehicle:getOwnerFarmId() == farmId
    if vehicle:getIsControlled() then
        if vehicle:getIsEntered() then
            if CrewList.isTestMode then
                return ORDER_TEST, vehicle:getControllerName()
            end
            return nil
        end
        if isOwned or vehicle.spec_enterable.controllerFarmId == farmId then
            return ORDER_MATE, vehicle:getControllerName()
        end
        return nil
    end
    if not isOwned then
        return nil
    end

    if vehicle.spec_aiJobVehicle ~= nil and vehicle.spec_aiJobVehicle.job ~= nil then
        if HudSettings.getIsOn("helpers") then
            return ORDER_HELPER, getHelperTitle(vehicle)
        end
    elseif TrailMeFollower.getIsFollowing(vehicle) then
        if HudSettings.getIsOn("followers") then
            return ORDER_FOLLOWER, TrailMeFollower.getTitle(vehicle)
        end
    elseif CrewList.isTestMode and vehicle.spec_drivable ~= nil then
        return ORDER_TEST, "TEST"
    end
    return nil
end

local function scan()
    CrewList.queue = {}
    CrewList.queueIndex = 1
    CrewList.pending = {}

    local farmId = g_currentMission:getFarmId()
    if not HudSettings.getIsOn("crew") or farmId == nil or farmId == FarmManager.SPECTATOR_FARM_ID then
        return
    end
    for _, vehicle in ipairs(g_currentMission.vehicleSystem.enterables) do
        local order, title = classify(vehicle, farmId)
        if order ~= nil then
            table.insert(CrewList.queue, { vehicle = vehicle, order = order, title = title or "" })
        end
    end
end

local function getDistanceText(vehicle)
    if g_localPlayer == nil then
        return nil
    end
    local ownVehicle = g_localPlayer:getCurrentVehicle()
    if ownVehicle ~= nil and ownVehicle.rootVehicle == vehicle.rootVehicle then
        return nil
    end

    local x1, _, z1
    if ownVehicle ~= nil then
        x1, _, z1 = getWorldTranslation(ownVehicle.rootNode)
    else
        x1, _, z1 = g_localPlayer:getPosition()
    end
    local x2, _, z2 = getWorldTranslation(vehicle.rootNode)
    local distance = MathUtil.vector2Length(x1 - x2, z1 - z2)
    local step = CrewList.DISTANCE_STEP
    return g_i18n:formatDistance(math.max(math.floor(distance / step + 0.5), 1) * step)
end

local function addAlert(parts, title, share)
    local text = string.format("%s %d%%", title, math.floor(share * 100 + 0.5))
    table.insert(parts, { text = text, isWarning = true })
end

local function addAlerts(parts, vehicle)
    if HudSettings.getIsOn("fuelAlert") then
        local share, _, fillType = VehicleState.getFuel(vehicle)
        if share ~= nil and share <= VehicleState.LOW_FUEL then
            addAlert(parts, g_fillTypeManager:getFillTypeTitleByIndex(fillType), share)
        end
    end
    if HudSettings.getIsOn("damageAlert") then
        local damage = VehicleState.getDamage(vehicle)
        if damage >= VehicleState.HIGH_DAMAGE then
            addAlert(parts, g_i18n:getText("MHUD_damage"), damage)
        end
    end
end

local function getRowText(vehicle, row)
    local text = CargoCollector.getText(row)
    if HudSettings.getIsOn("remainingTime") then
        local minutes = FillForecast.getMinutes(vehicle, row, CrewList.time)
        if minutes ~= nil then
            local format = g_i18n:getText(row.isSupply and "MHUD_emptyIn" or "MHUD_fullIn")
            text = string.format("%s %s", text, string.format(format, minutes))
        end
    end
    return text
end

local function createEntry(candidate)
    local vehicle = candidate.vehicle
    local parts = {}
    for _, row in ipairs(CargoCollector.collect(vehicle)) do
        table.insert(parts, { text = getRowText(vehicle, row), isWarning = row.isWarning == true })
    end
    addAlerts(parts, vehicle)
    if #parts == 0 then
        return nil
    end

    local title = candidate.title
    local distance = HudSettings.getIsOn("distance") and getDistanceText(vehicle) or nil
    if distance ~= nil then
        title = string.format("%s (%s)", title, distance)
    end
    return { order = candidate.order, sortTitle = candidate.title, title = title, parts = parts }
end

local function getIsBefore(a, b)
    if a.order ~= b.order then
        return a.order < b.order
    end
    if a.sortTitle ~= b.sortTitle then
        return a.sortTitle < b.sortTitle
    end
    return a.index < b.index
end

local function publish()
    for index, entry in ipairs(CrewList.pending) do
        entry.index = index
    end
    table.sort(CrewList.pending, getIsBefore)
    CrewList.entries = CrewList.pending
    CrewList.pending = {}
    CrewList.revision = CrewList.revision + 1
end

local function processCandidate(candidate)
    local vehicle = candidate.vehicle
    if not vehicle.isDeleted and not vehicle.isDeleting then
        local entry = createEntry(candidate)
        if entry ~= nil then
            table.insert(CrewList.pending, entry)
        end
    end
end


function CrewList.update(dt)
    CrewList.time = CrewList.time + dt
    CrewList.timer = CrewList.timer + dt

    local candidate = CrewList.queue[CrewList.queueIndex]
    if candidate ~= nil then
        CrewList.queueIndex = CrewList.queueIndex + 1
        processCandidate(candidate)
        if CrewList.queue[CrewList.queueIndex] == nil then
            publish()
        end
    elseif CrewList.timer >= CrewList.SCAN_INTERVAL then
        CrewList.timer = 0
        scan()
        if #CrewList.queue == 0 and #CrewList.entries > 0 then
            publish()
        end
    end
end
