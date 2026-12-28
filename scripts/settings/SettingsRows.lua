--
-- SettingsRows
--
-- Adds a section to the general settings of the in-game menu. The rows are copies of the ones the game
-- uses itself, so size, font and colours always match.
--
-- OGW
--

SettingsRows = {}

-- frames to wait for the menu before the section is given up
SettingsRows.MAX_ATTEMPTS = 60

SettingsRows.numAttempts = 0
SettingsRows.rows = {}


local function getTexts(definition)
    local texts = {}
    for index, choice in ipairs(definition.choices) do
        if definition.format ~= nil then
            texts[index] = string.format(definition.format, choice)
        else
            texts[index] = g_i18n:getText(choice == 1 and "ui_on" or "ui_off")
        end
    end
    return texts
end

local function assignFocusIds(element)
    element.focusId = FocusManager:serveAutoFocusId()
    for _, child in ipairs(element.elements) do
        assignFocusIds(child)
    end
end

local function createHeader(page, layout)
    for _, element in ipairs(layout.elements) do
        if element.name == "sectionHeader" then
            local header = element:clone(layout)
            header.focusId = FocusManager:serveAutoFocusId()
            header:setText(g_i18n:getText("MHUD_settings"))
            table.insert(page.controlsList, header)
            return header
        end
    end
    return nil
end

local function createRow(page, layout, definition)
    local box = page.multiVolumeVoiceBox:clone(layout)
    assignFocusIds(box)
    box.id = "coworkerHud_" .. definition.id .. "Box"

    local option, title = box.elements[1], box.elements[2]
    option.id = "coworkerHud_" .. definition.id
    option.target = SettingsRows
    option.onClickCallback = function(_, state)
        HudSettings.change(definition, definition.choices[state])
    end
    option:setTexts(getTexts(definition))
    option.elements[1]:setText(g_i18n:getText("MHUD_" .. definition.id .. "_tooltip"))
    title:setText(g_i18n:getText("MHUD_" .. definition.id .. "_title"))
    option:setDisabled(false)
    option:setCanChangeState(true)

    table.insert(page.controlsList, box)
    return { definition = definition, box = box, option = option }
end

-- Every section of the menu starts with the same colour again.
local function refresh()
    local isAlternate = true
    for _, row in ipairs(SettingsRows.rows) do
        row.option:setState(HudSettings.getState(row.definition, HudSettings.values[row.definition.id]))
        row.box:setImageColor(nil, unpack(InGameMenuSettingsFrame.COLOR_ALTERNATING[isAlternate]))
        isAlternate = not isAlternate
    end
end

-- The focus manager only knows the elements that were there when the page was loaded.
local function registerFocus()
    for _, row in ipairs(SettingsRows.rows) do
        local data = FocusManager.currentFocusData
        if data ~= nil and data.idToElementMapping ~= nil
                and data.idToElementMapping[row.box.focusId] == nil then
            FocusManager:loadElementFromCustomValues(row.box, nil, nil, false, false)
        end
    end
end


function SettingsRows.create()
    local menu = g_gui.screenControllers[InGameMenu]
    local page = menu ~= nil and menu.pageSettings or nil
    local layout = page ~= nil and page.generalSettingsLayout or nil
    if layout == nil or page.multiVolumeVoiceBox == nil then
        return false
    end

    -- the focus manager skips elements whose target has another name than the page
    SettingsRows.name = page.name
    SettingsRows.header = createHeader(page, layout)
    if SettingsRows.header == nil then
        return false
    end

    for _, definition in ipairs(HudSettings.LIST) do
        table.insert(SettingsRows.rows, createRow(page, layout, definition))
    end
    refresh()
    layout:invalidateLayout()

    FocusManager.setGui = Utils.appendedFunction(FocusManager.setGui, registerFocus)
    InGameMenuSettingsFrame.onFrameOpen = Utils.appendedFunction(InGameMenuSettingsFrame.onFrameOpen, refresh)
    return true
end

function SettingsRows.update()
    if SettingsRows.header ~= nil or SettingsRows.numAttempts >= SettingsRows.MAX_ATTEMPTS then
        return
    end

    SettingsRows.numAttempts = SettingsRows.numAttempts + 1
    if not SettingsRows.create() and SettingsRows.numAttempts == SettingsRows.MAX_ATTEMPTS then
        Logging.warning("%sThe settings could not be added to the menu", CoworkerHUD.LOG_PREFIX)
    end
end
