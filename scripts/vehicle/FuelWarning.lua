--
-- FuelWarning
--
-- Beeps while the tank of the own vehicle is nearly empty.
--
-- OGW
--

FuelWarning = {}

FuelWarning.FILENAME = "sounds/fuelWarning.ogg"
FuelWarning.REPEAT_TIME = 30000
-- The tank has to rise above this share before the next warning comes without a delay.
FuelWarning.REARM_SHARE = 0.12

FuelWarning.cooldown = 0


function FuelWarning.load()
    local sample = createSample("coworkerHudFuelWarning")
    if loadSample(sample, CoworkerHUD.DIRECTORY .. FuelWarning.FILENAME, false) then
        setSampleGroup(sample, AudioGroup.GUI)
        FuelWarning.sample = sample
    else
        delete(sample)
        Logging.warning("%sCould not load %s", CoworkerHUD.LOG_PREFIX, FuelWarning.FILENAME)
    end
end

function FuelWarning.delete()
    if FuelWarning.sample ~= nil then
        delete(FuelWarning.sample)
        FuelWarning.sample = nil
    end
    FuelWarning.cooldown = 0
end

function FuelWarning.update(dt)
    FuelWarning.cooldown = math.max(FuelWarning.cooldown - dt, 0)

    local share = OwnVehicle.fuelShare
    if share == nil then
        return
    end
    if share > FuelWarning.REARM_SHARE then
        FuelWarning.cooldown = 0
    elseif share < VehicleState.LOW_FUEL and FuelWarning.cooldown == 0 then
        FuelWarning.cooldown = FuelWarning.REPEAT_TIME
        local volume = HudSettings.values.beepVolume / 100
        if FuelWarning.sample ~= nil and volume > 0 then
            playSample(FuelWarning.sample, 1, volume, 0, 0, 0)
        end
    end
end
