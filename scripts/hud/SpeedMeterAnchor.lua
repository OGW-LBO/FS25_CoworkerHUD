--
-- SpeedMeterAnchor
--
-- Position and scale of the speed meter. Everything around it is placed in the reference pixels of the
-- dial, so it fits with every UI scale and screen format.
--
-- OGW
--

SpeedMeterAnchor = {}

SpeedMeterAnchor.DIAL_SIZE = 232


--- Returns whether the speed meter is on the screen.
function SpeedMeterAnchor.update(hud)
    local speedMeter = hud.speedMeter
    if speedMeter == nil or speedMeter.vehicle == nil or not speedMeter:getVisible() then
        return false
    end
    local dial = speedMeter.speedBg
    if dial == nil or dial.width <= 0 or dial.height <= 0 then
        return false
    end

    SpeedMeterAnchor.x, SpeedMeterAnchor.y = dial.x, dial.y
    SpeedMeterAnchor.top = dial.y + dial.height
    SpeedMeterAnchor.rightX = speedMeter:getPosition()
    SpeedMeterAnchor.pixelX = dial.width / SpeedMeterAnchor.DIAL_SIZE
    SpeedMeterAnchor.pixelY = dial.height / SpeedMeterAnchor.DIAL_SIZE
    SpeedMeterAnchor.centerX = dial.x + speedMeter.speedGaugeCenterOffsetX
    SpeedMeterAnchor.centerY = dial.y + speedMeter.speedGaugeCenterOffsetY
    SpeedMeterAnchor.fuelIcon = speedMeter.fuelIcon
    return true
end
