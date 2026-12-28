--
-- HudBackground
--
-- Background with rounded ends, made of the same images the HUD of the game uses.
--
-- OGW
--

HudBackground = {}
local HudBackground_mt = { __index = HudBackground }

HudBackground.WARNING_COLOR = { 1, 0.25, 0.25, 1 }


function HudBackground.new(slicePrefix)
    local self = setmetatable({}, HudBackground_mt)
    self.left = g_overlayManager:createOverlay(slicePrefix .. "_left", 0, 0, 0, 0)
    self.middle = g_overlayManager:createOverlay(slicePrefix .. "_middle", 0, 0, 0, 0)
    self.right = g_overlayManager:createOverlay(slicePrefix .. "_right", 0, 0, 0, 0)
    for _, overlay in ipairs({ self.left, self.middle, self.right }) do
        overlay:setColor(unpack(HUD.COLOR.BACKGROUND))
    end
    return self
end

function HudBackground:delete()
    self.left:delete()
    self.middle:delete()
    self.right:delete()
end

function HudBackground:draw(x, y, width, height, capWidth)
    self.left:setDimension(capWidth, height)
    self.left:setPosition(x, y)
    self.left:render()
    self.middle:setDimension(math.max(width - 2 * capWidth, 0), height)
    self.middle:setPosition(x + capWidth, y)
    self.middle:render()
    self.right:setDimension(capWidth, height)
    self.right:setPosition(x + width - capWidth, y)
    self.right:render()
end
