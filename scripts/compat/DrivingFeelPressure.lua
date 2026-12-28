--
-- DrivingFeelPressure
--
-- Driving Feel controls the tyre pressure and shows it in the dial until this mod draws its bar.
--
-- OGW
--

DrivingFeelPressure = {}

DrivingFeelPressure.MOD_NAME = "FS25_DrivingFeel"


local function getInterface()
    local environment = getfenv(0)[DrivingFeelPressure.MOD_NAME] or _G[DrivingFeelPressure.MOD_NAME]
    if type(environment) ~= "table" or type(environment.PressureDisplay) ~= "table" then
        return nil
    end
    return environment.PressureDisplay
end

--- Returns the pressure as text, or nil when the vehicle has no pressure system or drives as in the base game.
function DrivingFeelPressure.getText(vehicle)
    local interface = getInterface()
    if interface == nil or interface.getText == nil then
        return nil
    end
    return interface.getText(vehicle)
end

--- From now on the pressure is only shown by this mod, or not at all when the player turned it off.
function DrivingFeelPressure.takeOver()
    local interface = getInterface()
    if interface ~= nil and interface.takeOver ~= nil then
        interface.takeOver()
    end
end
