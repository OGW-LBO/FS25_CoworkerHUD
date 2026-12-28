-- Stand-in for the parts of the game the mod touches: vehicles with tanks, players, the menu and the HUD.

g_currentModName = "FS25_CoworkerHUD"
g_currentModDirectory = "mod/"
g_currentModSettingsDirectory = "modSettings/FS25_CoworkerHUD/"
if isDedicatedServer then g_dedicatedServer = {} end

function table.size(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
function math.clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
MathUtil = { vector2Length = function(x, z) return math.sqrt(x * x + z * z) end }
Utils = { appendedFunction = function(old, new) return function(...) old(...) new(...) end end }
warnings = {}
Logging = { info = function() end, warning = function(text, ...) table.insert(warnings, string.format(text, ...)) end }
listeners, commands = {}, {}
function addModEventListener(listener) table.insert(listeners, listener) end
function addConsoleCommand(name, _, method, target) commands[name] = function(...) return target[method](target, ...) end end
function removeConsoleCommand(name) commands[name] = nil end

-- texts and fill types
texts, missingTexts = { unit_literShort = "l", ui_on = "On", ui_off = "Off" }, {}
g_i18n = {
    getText = function(_, key)
        if texts[key] == nil then missingTexts[key] = true end
        return texts[key] or "?"
    end,
    formatNumber = function(_, value)
        local text = string.format("%d", value)
        while true do
            local count
            text, count = string.gsub(text, "^(-?%d+)(%d%d%d)", "%1,%2")
            if count == 0 then return text end
        end
    end,
    formatDistance = function(_, meters)
        return meters < 1000 and string.format("%d m", meters) or string.format("%.1f km", meters / 1000)
    end,
}
utf8Strlen = string.len
function utf8Substr(text, start, length) return string.sub(text, start + 1, start + length) end

FillType = {}
local fillTypes = {}
for index, data in ipairs({ { "UNKNOWN", "Unknown" }, { "WHEAT", "Wheat", "l", 0.00079 }, { "SEEDS", "Seeds", "l", 0.00035 },
        { "DIESEL", "Diesel", "l", 0.00085 }, { "ELECTRICCHARGE", "Electric", "kW", 0 }, { "EGG", "Eggs", "", 0.0005 },
        { "STRAW", "Straw", "l", 0.0001 }, { "FERTILIZER", "Fertilizer", "l", 0.001 }, { "TREESAPLINGS", "Saplings", "", 0.0001 },
        { "SILAGE_ADDITIVE", "Additive", "l", 0.001 } }) do
    FillType[data[1]] = index
    fillTypes[index] = { name = data[1], title = data[2], unitShort = data[3], massPerLiter = data[4] or 0 }
end
g_fillTypeManager = {
    getFillTypeByIndex = function(_, i) return fillTypes[i] end,
    getFillTypeNameByIndex = function(_, i) return fillTypes[i] and fillTypes[i].name end,
    getFillTypeTitleByIndex = function(_, i) return fillTypes[i] and fillTypes[i].title end,
}

-- vehicles
FillUnit, PalletFiller, TreePlanter, AttacherJoints, TensionBelts = {}, {}, {}, {}, {}
function FillUnit:getFillLevelInformation(superFunc, display)
    superFunc(self, display)
    for _, unit in ipairs(self.spec_fillUnit.fillUnits) do
        if unit.showOnHud then
            display:addFillLevel(unit.fillType, unit.fillLevel, unit.capacity, 0, false)
        end
    end
end
function PalletFiller:getFillLevelInformation(superFunc, display) superFunc(self, display) end
function TreePlanter:getFillLevelInformation(superFunc, display) superFunc(self, display) end
function AttacherJoints:getFillLevelInformation(superFunc, display)
    superFunc(self, display)
    for _, implement in pairs(self.spec_attacherJoints.attachedImplements) do
        implement.object:getFillLevelInformation(display)
    end
end
function TensionBelts:getFillLevelInformation(superFunc, display)
    superFunc(self, display)
    for _, data in pairs(self.spec_tensionBelts.objectsToJoint) do
        display:addFillLevel(data.object:getFillType(), data.object:getFillLevel(), data.object:getFillLevel())
    end
end

nodes = {}
function getWorldTranslation(node) return nodes[node][1], 0, nodes[node][2] end
local numNodes = 0
local methods = {}
function methods:getOwnerFarmId() return self.farmId end
function methods:getIsControlled() return self.driver ~= nil end
function methods:getIsEntered() return self.driver ~= nil and self.driver.isLocal == true end
function methods:getControllerName() return self.driver and self.driver.name or "" end
function methods:getName() return self.name end
function methods:getAttachedImplements() return self.spec_attacherJoints.attachedImplements end
function methods:getCurrentHelper() return self.spec_aiJobVehicle.currentHelper end
function methods:getDamageAmount() return self.damage end
function methods:getDamageShowOnHud() return true end
function methods:getMaxComponentMassReached() return false end
function methods:getTotalMass(onlyGivenVehicle)
    assert(onlyGivenVehicle, "the attached vehicles are added separately")
    return self.components[1].mass
end
function methods:getAdditionalComponentMass()
    local mass = 0
    for _, unit in ipairs(self.spec_fillUnit.fillUnits) do
        mass = mass + unit.fillLevel * fillTypes[unit.fillType].massPerLiter
    end
    return mass
end
function methods:getFillLevelInformation(display)
    local chain = { FillUnit }
    if self.spec_palletFiller then table.insert(chain, PalletFiller) end
    if self.spec_treePlanter then table.insert(chain, TreePlanter) end
    table.insert(chain, AttacherJoints)
    if self.spec_tensionBelts then table.insert(chain, TensionBelts) end
    local call = function() end
    for _, class in ipairs(chain) do
        local superFunc = call
        call = function(vehicle, sink) class.getFillLevelInformation(vehicle, superFunc, sink) end
    end
    call(self, display)
end

function tank(fillTypeName, fillLevel, capacity, isHidden)
    local fillType = FillType[fillTypeName]
    return { fillType = fillType, fillLevel = fillLevel, capacity = capacity, showOnHud = not isHidden,
        supportedFillTypes = { [fillType] = true, [99] = true }, fillTypeToDisplay = FillType.UNKNOWN, uiPrecision = 0 }
end

function newVehicle(data)
    numNodes = numNodes + 1
    local vehicle = setmetatable(data, { __index = methods })
    vehicle.name = vehicle.name or "Vehicle"
    vehicle.farmId = vehicle.farmId or 1
    vehicle.damage = vehicle.damage or 0
    vehicle.rootNode = numNodes
    nodes[numNodes] = { vehicle.x or 0, vehicle.z or 0 }
    vehicle.spec_fillUnit = { fillUnits = vehicle.tanks or {} }
    vehicle.spec_enterable = { controllerFarmId = vehicle.driver and vehicle.driver.farmId or 0 }
    vehicle.spec_aiJobVehicle = { job = vehicle.helper and {} or nil, currentHelper = vehicle.helper }
    vehicle.spec_attacherJoints = { attachedImplements = {} }
    vehicle.components = { { defaultMass = vehicle.mass or 5, mass = vehicle.mass or 5 } }
    vehicle.rootVehicle = vehicle
    vehicle.childVehicles = { vehicle }
    if vehicle.fuel ~= nil then
        vehicle.spec_motorized = { smoothedLoadPercentage = 0.46 }
        vehicle.spec_drivable = { odometerMilage = 12.34 }
    end
    if not vehicle.isImplement then
        table.insert(g_currentMission.vehicleSystem.enterables, vehicle)
    end
    for _, implement in ipairs(vehicle.implements or {}) do
        table.insert(vehicle.spec_attacherJoints.attachedImplements, { object = implement })
        for _, child in ipairs(implement.childVehicles) do
            child.rootVehicle = vehicle
            table.insert(vehicle.childVehicles, child)
        end
    end
    return vehicle
end
function implement(data) data.isImplement = true return newVehicle(data) end

SpeedMeterDisplay = { getVehicleFuelLevelAndCapacity = function(vehicle)
    if vehicle.fuel == nil then return nil end
    return vehicle.fuel * 400, 400, FillType[vehicle.fuelType or "DIESEL"]
end }

FarmManager = { SPECTATOR_FARM_ID = 0 }
myFarmId = 1
useMiles = false
GameSettings = { SETTING = { USE_MILES = "useMiles" } }
g_gameSettings = { getValue = function(_, key) return key == "useMiles" and useMiles end }
g_currentMission = {
    getFarmId = function() return myFarmId end,
    vehicleSystem = { enterables = {} },
    hud = {
        isVisible = true,
        inputHelp = { visible = false, getVisible = function(self) return self.visible end },
        gameInfoDisplay = { infoBgLeft = { x = 0.75, y = 0.92, width = 0.0052, height = 0.06 } },
        speedMeter = {
            vehicle = {}, visible = true, speedBg = { x = 0.9, y = 0.0278, width = 0.0483, height = 0.1719 },
            speedGaugeCenterOffsetX = 0.024, speedGaugeCenterOffsetY = 0.086, fuelIcon = { x = 0.97, y = 0.14, width = 0.01 },
            getVisible = function(self) return self.visible end, getPosition = function() return 0.9922, 0.0278 end,
        },
    },
}
g_hudAnchorLeft = 0.0078
g_localPlayer = { getCurrentVehicle = function(self) return self.vehicle end, getPosition = function() return 0, 0, 0 end }

-- files
files, folders = {}, {}
function createFolder(path) folders[path] = true end
local function xmlHandle(path, data)
    return {
        getInt = function(_, key) return data[key] end,
        setInt = function(_, key, value) assert(type(value) == "number", key) data[key] = value end,
        save = function() files[path] = data end, delete = function() end,
    }
end
XMLFile = {
    loadIfExists = function(_, path) return files[path] and xmlHandle(path, files[path]) or nil end,
    create = function(_, path) return xmlHandle(path, {}) end,
}

-- sound
AudioGroup = { GUI = 4 }
played, liveSamples, sampleGroups = {}, 0, {}
function createSample() liveSamples = liveSamples + 1 return liveSamples end
function loadSample(_, path) return path == "mod/sounds/fuelWarning.ogg" end
function setSampleGroup(sample, group) sampleGroups[sample] = group end
function playSample(_, _, volume) table.insert(played, volume) end
function delete() liveSamples = liveSamples - 1 end

-- menu
local elementMethods = {}
function elementMethods:clone(parent)
    local copy = newElement(self.name)
    for _, child in ipairs(self.elements) do table.insert(copy.elements, child:clone(nil)) end
    if parent ~= nil then table.insert(parent.elements, copy) end
    return copy
end
function elementMethods:setText(t) self.text = t end
function elementMethods:setTexts(t) self.texts = t end
function elementMethods:setState(s) self.state = s end
function elementMethods:setDisabled(d) self.disabled = d end
function elementMethods:setCanChangeState(c) self.canChange = c end
function elementMethods:setImageColor(_, r) assert(r ~= nil) self.color = r end
function elementMethods:invalidateLayout() end
function newElement(name, children)
    return setmetatable({ name = name, elements = children or {} }, { __index = elementMethods })
end
InGameMenu = {}
InGameMenuSettingsFrame = { COLOR_ALTERNATING = { [true] = { 1, 1, 1, 1 }, [false] = { 2, 2, 2, 1 } }, onFrameOpen = function() end }
local nextFocus = 0
FocusManager = { currentFocusData = { idToElementMapping = {} }, setGui = function() end,
    serveAutoFocusId = function() nextFocus = nextFocus + 1 return "f" .. nextFocus end,
    loadElementFromCustomValues = function(_, e) FocusManager.currentFocusData.idToElementMapping[e.focusId] = e end }
settingsLayout = newElement("layout", { newElement("sectionHeader") })
settingsPage = { name = "pageSettings", controlsList = {}, generalSettingsLayout = settingsLayout,
    multiVolumeVoiceBox = newElement("box", { newElement("option", { newElement("tooltip") }), newElement("title") }) }
isMenuOpen = false
g_gui = { screenControllers = { [InGameMenu] = { pageSettings = settingsPage } }, getIsGuiVisible = function() return isMenuOpen end }

-- drawing
HUD = { COLOR = { BACKGROUND = { 0, 0, 0, 0.8 }, ACTIVE = { 0, 1, 0, 1 } } }
RenderText = { ALIGN_LEFT = 0, ALIGN_CENTER = 1 }
liveOverlays, rendered, boxes, numMeasured = 0, {}, {}, 0
local color
local function newOverlay(name)
    liveOverlays = liveOverlays + 1
    return {
        setColor = function() end,
        setDimension = function(self, w, h) self.width, self.height = w, h end,
        setPosition = function(self, x, y) self.x, self.y = x, y end,
        render = function(self) table.insert(boxes, { name = name, x = self.x, y = self.y, width = self.width, height = self.height }) end,
        delete = function() liveOverlays = liveOverlays - 1 end,
    }
end
g_overlayManager = { createOverlay = function(_, slice) return newOverlay(slice) end }
Overlay = { new = function(path) return newOverlay(path) end }
function drawLine2D() end
function setTextBold() end
function setTextAlignment(alignment) textAlignment = alignment end
function setTextColor(r, g, b, a) assert(a ~= nil) color = { r, g, b } end
function getTextWidth(size, text) numMeasured = numMeasured + 1 return #text * size * 0.28 end
function renderText(x, y, size, text)
    table.insert(rendered, { x = x, y = y, size = size, text = text, isRed = color[1] == 1 and color[2] == 0.25 })
end

-- control
function step(seconds)
    for _ = 1, math.ceil(seconds * 1000 / 16) do
        for _, listener in ipairs(listeners) do listener:update(16) end
    end
end
function frame()
    rendered, boxes = {}, {}
    for _, listener in ipairs(listeners) do listener:draw() end
    local all = {}
    for _, item in ipairs(rendered) do table.insert(all, item.text) end
    return table.concat(all, "|")
end
function has(text) return string.find(frame(), text, 1, true) ~= nil end
function show(text) assert(has(text), "missing: " .. text .. "\n     in: " .. frame()) end
function hide(text) assert(not has(text), "unexpected: " .. text .. "\n     in: " .. frame()) end
function setting(id, value)
    for _, definition in ipairs(HudSettings.LIST) do
        if definition.id == id then HudSettings.change(definition, value) return end
    end
    error("no setting " .. id)
end
function isRed(text)
    frame()
    for _, item in ipairs(rendered) do
        if string.find(item.text, text, 1, true) then return item.isRed end
    end
    error("not shown: " .. text)
end
function mate(name, data)
    data = data or {}
    data.driver = { name = name, farmId = data.driverFarm or 1 }
    data.fuel = data.fuel or 0.5
    return newVehicle(data)
end
function me(data)
    data.driver = { name = "Me", farmId = 1, isLocal = true }
    data.fuel = data.fuel or 0.5
    local vehicle = newVehicle(data)
    g_localPlayer.vehicle = vehicle
    return vehicle
end
