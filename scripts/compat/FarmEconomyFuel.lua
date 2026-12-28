--
-- FarmEconomyFuel
--
-- Farm Economy calculates the consumption with its own settings and leaves the drawing to this mod.
--
-- OGW
--

FarmEconomyFuel = {}

FarmEconomyFuel.MOD_NAME = "FS25_FarmEconomy"


local function getInterface()
    local environment = getfenv(0)[FarmEconomyFuel.MOD_NAME] or _G[FarmEconomyFuel.MOD_NAME]
    if type(environment) ~= "table" or type(environment.DieselVerbrauch) ~= "table" then
        return nil
    end
    return environment.DieselVerbrauch
end

--- Returns the consumption and the name of the mode, or nil when there is nothing to show.
function FarmEconomyFuel.getTexts(vehicle)
    local interface = getInterface()
    if interface == nil or interface.getAnzeige == nil then
        return nil
    end

    local litersPerHour, _, mode, text = interface.getAnzeige(vehicle)
    if litersPerHour == nil then
        return nil
    end
    return text or string.format("%.0f l/h", litersPerHour), mode or ""
end
