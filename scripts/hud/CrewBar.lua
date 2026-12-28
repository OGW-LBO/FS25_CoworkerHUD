--
-- CrewBar
--
-- Draws the crew list to the left of clock and money.
--
-- OGW
--

CrewBar = {}

-- Reference pixels of the game, its info display is 65 high and the cap 10 wide.
CrewBar.INFO_HEIGHT = 65
CrewBar.INFO_CAP_WIDTH = 10
CrewBar.TEXT_SIZE = 17
CrewBar.TEXT_OFFSET_Y = 27
CrewBar.LINE_HEIGHT = 36
CrewBar.LINE_TEXT_OFFSET_Y = 12
CrewBar.PADDING = 12
CrewBar.GAP = 4
CrewBar.SEPARATOR_WIDTH = 2
CrewBar.SEPARATOR_SHARE = 0.54
-- The key help in the upper left corner is 330 wide.
CrewBar.HELP_WIDTH = 345
CrewBar.MIN_WIDTH = 300


function CrewBar.delete()
    if CrewBar.background ~= nil then
        CrewBar.background:delete()
        CrewBar.background = nil
    end
    CrewBar.layout = nil
end

local function getLeftLimit(hud, pixelX)
    local inputHelp = hud.inputHelp
    if inputHelp ~= nil and inputHelp:getVisible() then
        return g_hudAnchorLeft + CrewBar.HELP_WIDTH * pixelX
    end
    return g_hudAnchorLeft
end

local function getLines(textSize, pixelX, maxWidth)
    local layout = CrewBar.layout
    if layout == nil or layout.listRevision ~= CrewList.revision or layout.settingsRevision ~= HudSettings.revision
            or layout.textSize ~= textSize or math.abs(layout.maxWidth - maxWidth) > pixelX then
        local gap = CrewBar.PADDING * pixelX
        layout = {
            listRevision = CrewList.revision,
            settingsRevision = HudSettings.revision,
            textSize = textSize,
            maxWidth = maxWidth,
            lines = CrewBarLayout.create(CrewList.entries, textSize, gap, maxWidth, HudSettings.values.maxLines),
        }
        CrewBar.layout = layout
    end
    return layout.lines
end

local function drawLine(line, x, y, height, textY, textSize, pixelX)
    local separatorHeight = height * CrewBar.SEPARATOR_SHARE
    local separatorY = y + (height - separatorHeight) * 0.5
    for _, offsetX in ipairs(line.separators) do
        drawLine2D(x + offsetX, separatorY, x + offsetX, separatorY + separatorHeight,
            CrewBar.SEPARATOR_WIDTH * pixelX, 1, 1, 1, 0.3)
    end

    for _, piece in ipairs(line.pieces) do
        if piece.kind == CrewBarLayout.KIND_TITLE then
            setTextColor(unpack(HUD.COLOR.ACTIVE))
        elseif piece.kind == CrewBarLayout.KIND_WARNING then
            setTextColor(unpack(HudBackground.WARNING_COLOR))
        else
            setTextColor(1, 1, 1, 1)
        end
        renderText(x + piece.x, textY, textSize, piece.text)
    end
end

function CrewBar.draw(hud)
    local info = hud.gameInfoDisplay ~= nil and hud.gameInfoDisplay.infoBgLeft or nil
    if #CrewList.entries == 0 or info == nil or info.width <= 0 or info.height <= 0 then
        return
    end

    local pixelX, pixelY = info.width / CrewBar.INFO_CAP_WIDTH, info.height / CrewBar.INFO_HEIGHT
    local textSize = CrewBar.TEXT_SIZE * pixelY
    local padding = CrewBar.PADDING * pixelX
    local rightX = info.x - CrewBar.GAP * pixelX
    local maxWidth = rightX - getLeftLimit(hud, pixelX) - 2 * padding
    maxWidth = math.max(maxWidth, CrewBar.MIN_WIDTH * pixelX)

    if CrewBar.background == nil then
        CrewBar.background = HudBackground.new("gui.gameInfo")
    end

    local y, height, textOffsetY = info.y, info.height, CrewBar.TEXT_OFFSET_Y * pixelY
    for _, line in ipairs(getLines(textSize, pixelX, maxWidth)) do
        local width = line.width + 2 * padding
        CrewBar.background:draw(rightX - width, y, width, height, info.width)
        drawLine(line, rightX - width + padding, y, height, y + textOffsetY, textSize, pixelX)

        height, textOffsetY = CrewBar.LINE_HEIGHT * pixelY, CrewBar.LINE_TEXT_OFFSET_Y * pixelY
        y = y - CrewBar.GAP * pixelY - height
    end
end
