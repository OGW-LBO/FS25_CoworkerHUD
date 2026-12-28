--
-- MeterTexts
--
-- Draws the tank content above the fuel bar and the consumption in the dial.
--
-- OGW
--

MeterTexts = {}

MeterTexts.TEXT_SIZE = 11
-- Space between the fuel bar and its icon.
MeterTexts.FUEL_GAP = 14
-- Below the speed unit and above the operating hours.
MeterTexts.CONSUMPTION_OFFSET_Y = -39


local function drawFuelLevel(text)
    local icon = SpeedMeterAnchor.fuelIcon
    if icon == nil then
        return
    end

    local pixelY = SpeedMeterAnchor.pixelY
    local y = icon.y - (MeterTexts.FUEL_GAP + MeterTexts.TEXT_SIZE) * pixelY * 0.5
    if OwnVehicle.fuelShare < VehicleState.LOW_FUEL then
        setTextColor(unpack(HudBackground.WARNING_COLOR))
    else
        setTextColor(1, 1, 1, 1)
    end
    setTextAlignment(RenderText.ALIGN_CENTER)
    renderText(icon.x + icon.width * 0.5, y, MeterTexts.TEXT_SIZE * pixelY, text)
    setTextAlignment(RenderText.ALIGN_LEFT)
end

local function drawConsumption(text, mode)
    local textSize = MeterTexts.TEXT_SIZE * SpeedMeterAnchor.pixelY
    local y = SpeedMeterAnchor.centerY + MeterTexts.CONSUMPTION_OFFSET_Y * SpeedMeterAnchor.pixelY
    local modeText = mode ~= "" and mode .. "  " or ""
    local modeWidth = modeText ~= "" and getTextWidth(textSize, modeText) or 0
    local x = SpeedMeterAnchor.centerX - (modeWidth + getTextWidth(textSize, text)) * 0.5

    if modeWidth > 0 then
        setTextColor(unpack(HUD.COLOR.ACTIVE))
        renderText(x, y, textSize, modeText)
    end
    setTextColor(1, 1, 1, 1)
    renderText(x + modeWidth, y, textSize, text)
end


function MeterTexts.draw()
    local texts = OwnVehicle.texts
    if texts.fuel ~= nil and HudSettings.getIsOn("fuelLevel") then
        drawFuelLevel(texts.fuel)
    end
    if texts.consumption ~= nil and HudSettings.getIsOn("consumption") then
        drawConsumption(texts.consumption, texts.consumptionMode)
    end
end
