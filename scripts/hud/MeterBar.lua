--
-- MeterBar
--
-- Bar at the speed meter with mass, odometer, engine load and tyre pressure of the own vehicle.
--
-- OGW
--

MeterBar = {}

-- Reference pixels of the dial.
MeterBar.HEIGHT = 26
MeterBar.GAP = 3
MeterBar.PADDING = 10
MeterBar.CAP_WIDTH = 6
MeterBar.TEXT_SIZE = 16
MeterBar.ICON_SIZE = 15
MeterBar.ICON_GAP = 5
MeterBar.MIN_BLOCK_GAP = 28
MeterBar.SEPARATOR_WIDTH = 2
MeterBar.SEPARATOR_HEIGHT = 12

-- Screen coordinate, the bar never touches the edge.
MeterBar.MIN_Y = 0.004
-- With less space below the dial the bar moves above it, smaller text would be hard to read.
MeterBar.MIN_SCALE = 0.8

local ICON_FILES = { tractor = "images/tractor.dds", trailer = "images/trailer.dds", odometer = "images/odometer.dds" }


function MeterBar.delete()
    if MeterBar.background ~= nil then
        MeterBar.background:delete()
        MeterBar.background = nil
        for _, icon in pairs(MeterBar.icons) do
            icon:delete()
        end
        MeterBar.icons = nil
    end
    MeterBar.layout = nil
end

local function createOverlays()
    MeterBar.background = HudBackground.new("gui.progressbar")
    MeterBar.icons = {}
    for name, filename in pairs(ICON_FILES) do
        local icon = Overlay.new(CoworkerHUD.DIRECTORY .. filename, 0, 0, 0, 0)
        icon:setColor(unpack(HUD.COLOR.ACTIVE))
        MeterBar.icons[name] = icon
    end
end

-- A block is a list of icons and texts that belong together.
local function getBlocks()
    local texts, blocks = OwnVehicle.texts, {}
    if texts.mass ~= nil and HudSettings.getIsOn("mass") then
        if texts.attachedMass ~= nil then
            table.insert(blocks, {
                { icon = "tractor" }, { text = texts.mass .. "  (" },
                { icon = "trailer" }, { text = texts.attachedMass .. ")" },
            })
        else
            table.insert(blocks, { { icon = "tractor" }, { text = texts.mass } })
        end
    end
    if texts.odometer ~= nil and HudSettings.getIsOn("odometer") then
        table.insert(blocks, { { icon = "odometer" }, { text = texts.odometer } })
    end
    if texts.engineLoad ~= nil and HudSettings.getIsOn("engineLoad") then
        table.insert(blocks, { { text = texts.engineLoad } })
    end
    if texts.tyrePressure ~= nil and HudSettings.getIsOn("tyrePressure") then
        table.insert(blocks, { { text = texts.tyrePressure } })
    end
    return blocks
end

local function measureBlock(block, textSize, pixelX)
    local width = 0
    for _, item in ipairs(block) do
        item.x = width
        if item.icon ~= nil then
            width = width + (MeterBar.ICON_SIZE + MeterBar.ICON_GAP) * pixelX
        else
            width = width + getTextWidth(textSize, item.text)
        end
    end
    block.width = width
    return width
end

-- The blocks share the width of the speed meter, the bar only gets wider when they do not fit.
local function createLayout(textSize, minWidth, pixelX)
    local layout = { items = {}, separators = {}, width = minWidth }
    local blocks, contentWidth = getBlocks(), 0
    for _, block in ipairs(blocks) do
        contentWidth = contentWidth + measureBlock(block, textSize, pixelX)
    end

    local numGaps = math.max(#blocks - 1, 0)
    local padding = MeterBar.PADDING * pixelX
    layout.width = math.max(minWidth, contentWidth + 2 * padding + numGaps * MeterBar.MIN_BLOCK_GAP * pixelX)
    local freeWidth = layout.width - 2 * padding - contentWidth
    local gap = numGaps > 0 and freeWidth / numGaps or 0
    local x = padding + (numGaps == 0 and freeWidth * 0.5 or 0)
    for index, block in ipairs(blocks) do
        for _, item in ipairs(block) do
            item.x = x + item.x
            table.insert(layout.items, item)
        end
        x = x + block.width
        if index < #blocks then
            table.insert(layout.separators, x + gap * 0.5)
            x = x + gap
        end
    end
    return layout
end

local function getLayout(textSize, minWidth, pixelX)
    local layout = MeterBar.layout
    if layout == nil or layout.valuesRevision ~= OwnVehicle.revision or layout.settingsRevision ~= HudSettings.revision
            or layout.textSize ~= textSize or layout.minWidth ~= minWidth then
        layout = createLayout(textSize, minWidth, pixelX)
        layout.valuesRevision = OwnVehicle.revision
        layout.settingsRevision = HudSettings.revision
        layout.textSize = textSize
        layout.minWidth = minWidth
        MeterBar.layout = layout
    end
    return layout
end

local function getPlacement(hud)
    local pixelY = SpeedMeterAnchor.pixelY
    local height, gap = MeterBar.HEIGHT * pixelY, MeterBar.GAP * pixelY
    local space = SpeedMeterAnchor.y - MeterBar.MIN_Y - gap
    if space >= height then
        return SpeedMeterAnchor.y - gap - height, height
    elseif space >= height * MeterBar.MIN_SCALE then
        return MeterBar.MIN_Y, space
    end

    local y = SpeedMeterAnchor.top + gap
    local fillLevels = hud.fillLevelsDisplay
    if fillLevels ~= nil and fillLevels.vehicle ~= nil and fillLevels.bgLeft ~= nil
            and fillLevels.fillLevelData ~= nil and #fillLevels.fillLevelData > 0 then
        y = math.max(y, fillLevels.bgLeft.y + fillLevels.bgLeft.height + gap)
    end
    return y, height
end


function MeterBar.draw(hud)
    if OwnVehicle.texts.tyrePressure ~= nil then
        DrivingFeelPressure.takeOver()
    end

    local pixelX, pixelY = SpeedMeterAnchor.pixelX, SpeedMeterAnchor.pixelY
    local y, height = getPlacement(hud)
    local textSize = math.min(MeterBar.TEXT_SIZE * pixelY, height * 0.62)
    local layout = getLayout(textSize, SpeedMeterAnchor.rightX - SpeedMeterAnchor.x, pixelX)
    if #layout.items == 0 then
        return
    end
    if MeterBar.background == nil then
        createOverlays()
    end

    local x = SpeedMeterAnchor.rightX - layout.width
    MeterBar.background:draw(x, y, layout.width, height, MeterBar.CAP_WIDTH * pixelX)

    local iconWidth, iconHeight = MeterBar.ICON_SIZE * pixelX, MeterBar.ICON_SIZE * pixelY
    local textY = y + height * 0.5 - textSize * 0.36
    setTextColor(1, 1, 1, 1)
    for _, item in ipairs(layout.items) do
        if item.icon ~= nil then
            local icon = MeterBar.icons[item.icon]
            icon:setDimension(iconWidth, iconHeight)
            icon:setPosition(x + item.x, y + (height - iconHeight) * 0.5)
            icon:render()
        else
            renderText(x + item.x, textY, textSize, item.text)
        end
    end

    local separatorHeight = MeterBar.SEPARATOR_HEIGHT * pixelY
    local separatorY = y + (height - separatorHeight) * 0.5
    for _, offsetX in ipairs(layout.separators) do
        drawLine2D(x + offsetX, separatorY, x + offsetX, separatorY + separatorHeight,
            MeterBar.SEPARATOR_WIDTH * pixelX, 1, 1, 1, 0.25)
    end
end
