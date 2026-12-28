--
-- HudSettings
--
-- Definitions, values and storage of the settings. They only concern the display on this computer, so
-- every player has their own and nothing is sent.
--
-- OGW
--

HudSettings = {}

HudSettings.FILE_NAME = "settings.xml"

local ON_OFF = { 0, 1 }

-- The order is also the order in the menu.
HudSettings.LIST = {
    { id = "crew", default = 1, choices = ON_OFF },
    { id = "helpers", default = 1, choices = ON_OFF },
    { id = "followers", default = 1, choices = ON_OFF },
    { id = "maxLines", default = 3, choices = { 1, 2, 3, 4, 5, 6 }, format = "%d" },
    { id = "distance", default = 1, choices = ON_OFF },
    { id = "remainingTime", default = 1, choices = ON_OFF },
    { id = "fuelAlert", default = 1, choices = ON_OFF },
    { id = "damageAlert", default = 1, choices = ON_OFF },
    { id = "mass", default = 1, choices = ON_OFF },
    { id = "odometer", default = 1, choices = ON_OFF },
    { id = "engineLoad", default = 1, choices = ON_OFF },
    { id = "tyrePressure", default = 1, choices = ON_OFF },
    { id = "fuelLevel", default = 1, choices = ON_OFF },
    { id = "consumption", default = 1, choices = ON_OFF },
    { id = "beepVolume", default = 70, choices = { 0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100 }, format = "%d %%" },
}

HudSettings.values = {}
-- Changes with every setting, so the displays know when to lay out again.
HudSettings.revision = 0

for _, definition in ipairs(HudSettings.LIST) do
    HudSettings.values[definition.id] = definition.default
end


function HudSettings.getIsOn(id)
    return HudSettings.values[id] ~= 0
end

--- Returns the index of the choice that is closest to the value.
function HudSettings.getState(definition, value)
    local state, smallestDifference = 1, math.huge
    for index, choice in ipairs(definition.choices) do
        local difference = math.abs(choice - value)
        if difference < smallestDifference then
            state, smallestDifference = index, difference
        end
    end
    return state
end

function HudSettings.change(definition, value)
    HudSettings.values[definition.id] = value
    HudSettings.revision = HudSettings.revision + 1
    HudSettings.saveToFile()
end

function HudSettings.loadFromFile()
    if CoworkerHUD.SETTINGS_DIRECTORY == nil then
        return
    end

    local xmlFile = XMLFile.loadIfExists("coworkerHudSettings", CoworkerHUD.SETTINGS_DIRECTORY .. HudSettings.FILE_NAME)
    if xmlFile == nil then
        return
    end

    for _, definition in ipairs(HudSettings.LIST) do
        local value = xmlFile:getInt("coworkerHud." .. definition.id)
        if value ~= nil then
            HudSettings.values[definition.id] = definition.choices[HudSettings.getState(definition, value)]
        end
    end
    xmlFile:delete()
    HudSettings.revision = HudSettings.revision + 1
end

function HudSettings.saveToFile()
    if CoworkerHUD.SETTINGS_DIRECTORY == nil then
        return
    end

    createFolder(CoworkerHUD.SETTINGS_DIRECTORY)
    local path = CoworkerHUD.SETTINGS_DIRECTORY .. HudSettings.FILE_NAME
    local xmlFile = XMLFile.create("coworkerHudSettings", path, "coworkerHud")
    if xmlFile == nil then
        Logging.warning("%sCould not write %s", CoworkerHUD.LOG_PREFIX, path)
        return
    end

    for _, definition in ipairs(HudSettings.LIST) do
        xmlFile:setInt("coworkerHud." .. definition.id, HudSettings.values[definition.id])
    end
    xmlFile:save()
    xmlFile:delete()
end
