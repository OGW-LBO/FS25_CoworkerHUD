--
-- OwnVehicle
--
-- Values of the vehicle the player drives, as the texts that are shown at the speed meter.
--
-- OGW
--

OwnVehicle = {}

OwnVehicle.UPDATE_INTERVAL = 200
OwnVehicle.MIN_ATTACHED_MASS = 0.05
OwnVehicle.MILES_PER_KILOMETER = 0.621371

OwnVehicle.timer = OwnVehicle.UPDATE_INTERVAL
-- Changes with every new text, so the display knows when to measure again.
OwnVehicle.revision = 0
OwnVehicle.texts = {}


function OwnVehicle.reset()
    OwnVehicle.vehicle = nil
    OwnVehicle.fuelShare = nil
    OwnVehicle.texts = {}
    OwnVehicle.timer = OwnVehicle.UPDATE_INTERVAL
end

local function getDrivenVehicle()
    if g_localPlayer == nil then
        return nil
    end
    local vehicle = g_localPlayer:getCurrentVehicle()
    if vehicle == nil or vehicle.getIsEntered == nil or not vehicle:getIsEntered() then
        return nil
    end
    return vehicle
end

local function setText(key, text)
    if OwnVehicle.texts[key] ~= text then
        OwnVehicle.texts[key] = text
        OwnVehicle.revision = OwnVehicle.revision + 1
    end
end

local function getOdometerText(kilometers)
    if g_gameSettings:getValue(GameSettings.SETTING.USE_MILES) then
        return string.format("%.1f mi", kilometers * OwnVehicle.MILES_PER_KILOMETER)
    end
    return string.format("%.1f km", kilometers)
end

local function updateTexts(vehicle)
    local odometer, engineLoad, mass, attachedMass, fuel
    if vehicle ~= nil then
        if vehicle.spec_drivable ~= nil then
            odometer = getOdometerText(vehicle.spec_drivable.odometerMilage)
        end
        if vehicle.spec_motorized ~= nil then
            local share = math.clamp(vehicle.spec_motorized.smoothedLoadPercentage, 0, 1)
            engineLoad = string.format("%s %d %%", g_i18n:getText("MHUD_load"), math.floor(share * 100 + 0.5))
        end

        mass = string.format("%.1f t", VehicleState.getMass(vehicle))
        local attached = VehicleState.getAttachedMass(vehicle)
        if attached > OwnVehicle.MIN_ATTACHED_MASS then
            attachedMass = string.format("%.1f t", attached)
        end

        local share, level, fillType = VehicleState.getFuel(vehicle)
        OwnVehicle.fuelShare = share
        if share ~= nil then
            fuel = CargoCollector.formatAmount(string.format("%d", math.floor(level + 0.5)), fillType)
        end
    else
        OwnVehicle.fuelShare = nil
    end

    setText("odometer", odometer)
    setText("engineLoad", engineLoad)
    setText("mass", mass)
    setText("attachedMass", attachedMass)
    setText("fuel", fuel)

    local consumption, mode, tyrePressure
    if vehicle ~= nil then
        consumption, mode = FarmEconomyFuel.getTexts(vehicle)
        tyrePressure = DrivingFeelPressure.getText(vehicle)
    end
    setText("consumption", consumption)
    setText("consumptionMode", mode)
    setText("tyrePressure", tyrePressure)
end

function OwnVehicle.update(dt)
    OwnVehicle.timer = OwnVehicle.timer + dt
    local vehicle = getDrivenVehicle()
    if vehicle ~= OwnVehicle.vehicle or OwnVehicle.timer >= OwnVehicle.UPDATE_INTERVAL then
        OwnVehicle.timer = 0
        OwnVehicle.vehicle = vehicle
        updateTexts(vehicle)
    end
end
