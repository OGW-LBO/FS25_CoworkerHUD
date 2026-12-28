--
-- VehicleState
--
-- Reads mass, fuel and damage of a combination.
--
-- OGW
--

VehicleState = {}

-- The speed meter of the game uses the same limits for its red bars.
VehicleState.LOW_FUEL = 0.1
VehicleState.HIGH_DAMAGE = 0.8


--- Returns the mass with the load in tons. The game only refreshes component.mass while the vehicle is
--- updated. On a client that can be later than the fill level, so the difference is added here.
function VehicleState.getMass(vehicle)
    local mass = vehicle:getTotalMass(true)
    if not vehicle.isServer then
        for _, component in ipairs(vehicle.components) do
            if component.defaultMass ~= nil then
                local loadedMass = component.defaultMass + vehicle:getAdditionalComponentMass(component)
                mass = mass + loadedMass - component.mass
            end
        end
    end
    return mass
end

--- Returns the mass of everything that is attached, directly or not.
function VehicleState.getAttachedMass(vehicle)
    local mass = 0
    if vehicle.getAttachedImplements ~= nil then
        for _, implement in ipairs(vehicle:getAttachedImplements()) do
            if implement.object ~= nil then
                mass = mass + VehicleState.getMass(implement.object) + VehicleState.getAttachedMass(implement.object)
            end
        end
    end
    return mass
end

--- Returns the share of the tank or the battery, the level and its fill type, or nil without one.
function VehicleState.getFuel(vehicle)
    if vehicle.spec_motorized == nil or vehicle.spec_fillUnit == nil then
        return nil
    end
    local level, capacity, fillType = SpeedMeterDisplay.getVehicleFuelLevelAndCapacity(vehicle)
    if level == nil or capacity == nil or capacity <= 0 then
        return nil
    end
    return level / capacity, level, fillType
end

--- Returns the worst damage in the combination.
function VehicleState.getDamage(vehicle)
    local damage = 0
    for _, child in ipairs(vehicle.rootVehicle.childVehicles) do
        if child.getDamageAmount ~= nil and child:getDamageShowOnHud() then
            damage = math.max(damage, child:getDamageAmount())
        end
    end
    return damage
end
