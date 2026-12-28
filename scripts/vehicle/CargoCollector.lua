--
-- CargoCollector
--
-- Collects what a combination carries. The vehicles report their fill levels themselves, the same way
-- they do it for the fill level display of the game, so hidden tanks stay hidden and bales and pallets
-- are included.
--
-- OGW
--

CargoCollector = {}

CargoCollector.FULL_PERCENT = 95
CargoCollector.EMPTY_PERCENT = 15
-- Smaller tanks, for silage additive and the like, are only listed with something in them.
CargoCollector.MIN_EMPTY_CAPACITY = 200

-- Needed for driving, not a load.
local IGNORED = { DIESEL = true, DEF = true, AIR = true, ELECTRICCHARGE = true, METHANE = true }

-- Used up at work: a full tank is fine, an empty one needs a refill.
local SUPPLIES = {
    SEEDS = true, FERTILIZER = true, LIQUIDFERTILIZER = true, HERBICIDE = true, LIME = true, MANURE = true,
    LIQUIDMANURE = true, DIGESTATE = true, WATER = true, MINERAL_FEED = true, ROADSALT = true,
    SILAGE_ADDITIVE = true, LIQUIDSEEDTREATMENT = true, TREESAPLINGS = true, RICESAPLINGS = true, POPLAR = true,
}

local FillSink = {}
local FillSink_mt = { __index = FillSink }

local function newSink()
    return setmetatable({ rows = {}, rowByFillType = {}, isSupply = false }, FillSink_mt)
end

-- Called by the vehicles, with the arguments of FillLevelsDisplay:addFillLevel.
function FillSink:addFillLevel(fillType, fillLevel, capacity)
    fillType = fillType or FillType.UNKNOWN
    local row = self.rowByFillType[fillType]
    if row == nil then
        row = { fillType = fillType, level = 0, capacity = 0, isSupply = false }
        self.rowByFillType[fillType] = row
        table.insert(self.rows, row)
    end
    row.level = row.level + fillLevel
    row.capacity = row.capacity + capacity
    row.isSupply = row.isSupply or self.isSupply
end

-- Replaces the next function in the chain, so a vehicle only reports its own tanks.
local function stopChain()
end

local function getIsDispenser(vehicle)
    return vehicle.spec_sprayer ~= nil or vehicle.spec_manureBarrel ~= nil
        or vehicle.spec_sowingMachine ~= nil or vehicle.spec_mixerWagon ~= nil
end

local function collectTanks(rootVehicle)
    local sink = newSink()
    for _, vehicle in ipairs(rootVehicle.childVehicles) do
        sink.isSupply = getIsDispenser(vehicle)
        if vehicle.spec_treePlanter ~= nil then
            TreePlanter.getFillLevelInformation(vehicle, stopChain, sink)
        end
        if vehicle.spec_fillUnit ~= nil then
            FillUnit.getFillLevelInformation(vehicle, stopChain, sink)
        end
        if vehicle.spec_palletFiller ~= nil then
            PalletFiller.getFillLevelInformation(vehicle, stopChain, sink)
        end
    end
    return sink
end

local function getIsListed(row)
    local name = g_fillTypeManager:getFillTypeNameByIndex(row.fillType)
    return IGNORED[name] == nil and (row.level >= 1 or row.capacity >= CargoCollector.MIN_EMPTY_CAPACITY)
end

local function finishTank(row)
    local name = g_fillTypeManager:getFillTypeNameByIndex(row.fillType)
    row.isSupply = row.isSupply or SUPPLIES[name] == true
    if row.level < 1 then
        row.level = 0
    end
    if row.capacity > 0 then
        row.percent = math.floor(row.level / row.capacity * 100 + 0.5)
        if row.isSupply then
            row.isWarning = row.percent <= CargoCollector.EMPTY_PERCENT
        else
            row.isWarning = row.percent >= CargoCollector.FULL_PERCENT
        end
    end
    return row
end


--- Returns a row for each fill type. Tanks have a percent, bales and pallets on top only an amount.
function CargoCollector.collect(vehicle)
    local rootVehicle = vehicle.rootVehicle
    local tanks, everything = collectTanks(rootVehicle), newSink()
    if rootVehicle.getFillLevelInformation ~= nil then
        rootVehicle:getFillLevelInformation(everything)
    end

    local rows = {}
    for _, row in ipairs(tanks.rows) do
        if getIsListed(row) then
            table.insert(rows, finishTank(row))
        end
    end
    for _, row in ipairs(everything.rows) do
        local tank = tanks.rowByFillType[row.fillType]
        local level = row.level - (tank ~= nil and tank.level or 0)
        if level >= 1 and row.fillType ~= FillType.UNKNOWN and getIsListed(row) then
            table.insert(rows, { fillType = row.fillType, level = level })
        end
    end
    return rows
end

function CargoCollector.getUnit(fillType)
    local desc = g_fillTypeManager:getFillTypeByIndex(fillType)
    if desc == nil or desc.unitShort == nil or fillType == FillType.UNKNOWN then
        return g_i18n:getText("unit_literShort")
    end
    return desc.unitShort
end

--- Returns an amount with the unit of its fill type, pieces have none.
function CargoCollector.formatAmount(text, fillType)
    local unit = CargoCollector.getUnit(fillType)
    return unit ~= "" and string.format("%s %s", text, unit) or text
end

function CargoCollector.getText(row)
    local title = g_i18n:getText("MHUD_empty")
    if row.fillType ~= FillType.UNKNOWN then
        title = g_fillTypeManager:getFillTypeTitleByIndex(row.fillType)
    end

    local level = g_i18n:formatNumber(math.floor(row.level + 0.5), 0)
    if row.percent == nil then
        return string.format("%s %s", title, CargoCollector.formatAmount(level, row.fillType))
    end
    local amount = string.format("%s / %s", level, g_i18n:formatNumber(math.floor(row.capacity + 0.5), 0))
    return string.format("%s %s (%d%%)", title, CargoCollector.formatAmount(amount, row.fillType), row.percent)
end
