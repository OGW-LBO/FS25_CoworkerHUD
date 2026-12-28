--
-- CoworkerHUD
--
-- Entry point. The mod only displays what the game synchronizes anyway, so no data is sent and on a
-- dedicated server it stays inactive.
--
-- OGW
--

CoworkerHUD = {}

CoworkerHUD.LOG_PREFIX = "[CoworkerHUD] "

-- Only valid while the mod is being loaded, later the variables belong to another mod.
CoworkerHUD.DIRECTORY = g_currentModDirectory
CoworkerHUD.SETTINGS_DIRECTORY = g_currentModSettingsDirectory

CoworkerHUD.isActive = false


function CoworkerHUD:loadMap()
    if g_dedicatedServer ~= nil then
        return
    end

    CoworkerHUD.isActive = true
    HudSettings.loadFromFile()
    FuelWarning.load()
    addConsoleCommand("mhudTest", "Toggles the test mode of the Coworker HUD", "consoleCommandTest", CoworkerHUD)
end

function CoworkerHUD:deleteMap()
    if not CoworkerHUD.isActive then
        return
    end

    CoworkerHUD.isActive = false
    removeConsoleCommand("mhudTest")
    FuelWarning.delete()
    CrewBar.delete()
    MeterBar.delete()
    CrewList.reset()
    OwnVehicle.reset()
end

function CoworkerHUD:update(dt)
    if CoworkerHUD.isActive then
        SettingsRows.update()
        OwnVehicle.update(dt)
        FuelWarning.update(dt)
        CrewList.update(dt)
    end
end

function CoworkerHUD:draw()
    if not CoworkerHUD.isActive then
        return
    end

    local hud = g_currentMission.hud
    if hud == nil or hud.isVisible == false or g_gui:getIsGuiVisible() then
        return
    end

    setTextBold(false)
    setTextAlignment(RenderText.ALIGN_LEFT)
    CrewBar.draw(hud)
    if SpeedMeterAnchor.update(hud) then
        MeterBar.draw(hud)
        MeterTexts.draw()
    end
    setTextAlignment(RenderText.ALIGN_LEFT)
    setTextColor(1, 1, 1, 1)
end

function CoworkerHUD:consoleCommandTest()
    CrewList.isTestMode = not CrewList.isTestMode
    CrewList.restart()
    return string.format("Coworker HUD test mode: %s", CrewList.isTestMode and "on" or "off")
end

addModEventListener(CoworkerHUD)
