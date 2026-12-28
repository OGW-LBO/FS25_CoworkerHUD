"""Runs the mod on top of a simulated game: crew bar, own vehicle, warnings, menu, files and cleanup.

Usage: py tests/run_tests.py [path to the extracted dataS/scripts]
With the game scripts the vehicles report their fill levels with the real functions.
"""
import os
import re
import sys
import xml.etree.ElementTree as ET

from lupa import lua51

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
GAME = sys.argv[1] if len(sys.argv) > 1 else None
CLASSES = ("FillUnit", "PalletFiller", "TreePlanter", "AttacherJoints")


def read(path):
    with open(path, encoding="utf-8") as file:
        return file.read()


def new_game(is_dedicated_server=False):
    lua = lua51.LuaRuntime(unpack_returned_tuples=True)
    lua.execute("isDedicatedServer = %s" % str(is_dedicated_server).lower())
    lua.execute(read(os.path.join(HERE, "game_stub.lua")))
    load = lua.eval("function(code, name) local f, e = loadstring(code, name) if f == nil then error(e) end f() end")
    if GAME:
        lua.execute("g_currentMission.missionInfo = { trailerFillLimit = false }")
        for name in CLASSES:
            code = read(os.path.join(GAME, "vehicles/specializations/%s.lua" % name))
            load(re.search(r"^function %s:getFillLevelInformation.*?^end" % name, code, re.S | re.M).group(0), "=" + name)
    for node in ET.parse(os.path.join(ROOT, "l10n/l10n_en.xml")).getroot().iter("text"):
        lua.globals().texts[node.get("name")] = node.get("text")
    for node in ET.parse(os.path.join(ROOT, "modDesc.xml")).getroot().iter("sourceFile"):
        load(read(os.path.join(ROOT, node.get("filename"))), "=" + node.get("filename"))
    # from now on the variable belongs to another mod
    lua.execute('g_currentModSettingsDirectory = "modSettings/FS25_YieldFactor/"')
    lua.execute("for _, listener in ipairs(listeners) do listener:loadMap() end")
    return lua


TESTS = {
    "crew: load of the whole combination with distance": """
        me({})
        mate("Max", { x = 347, implements = { implement({ tanks = { tank("WHEAT", 12500, 18000) } }) } })
        step(1)
        show("Max (350 m): |Wheat 12,500 / 18,000 l (69%)")
        assert(not isRed("Wheat"))
    """,
    "crew: contractors on our vehicles and mates on borrowed ones, nobody else": """
        mate("Contractor", { driverFarm = 2, tanks = { tank("WHEAT", 5000, 9000) } })
        mate("Borrower", { farmId = 3, driverFarm = 1, tanks = { tank("WHEAT", 5000, 9000) } })
        mate("Stranger", { farmId = 3, driverFarm = 3, tanks = { tank("WHEAT", 5000, 9000) } })
        step(1)
        show("Contractor") show("Borrower") hide("Stranger")
        myFarmId = 0
        step(1)
        hide("Contractor")
    """,
    "crew: red for a full load and an empty supply": """
        mate("A", { tanks = { tank("WHEAT", 9600, 10000) } })
        mate("B", { tanks = { tank("SEEDS", 100, 1000) } })
        mate("C", { tanks = { tank("FERTILIZER", 1000, 1000) } })
        mate("D", { spec_sprayer = {}, tanks = { tank("STRAW", 10, 1000) } })
        step(1)
        assert(isRed("Wheat") and isRed("Seeds") and not isRed("Fertilizer") and isRed("Straw"))
    """,
    "crew: hidden tanks, fuel and small empty tanks stay out": """
        mate("A", { tanks = { tank("WHEAT", 500, 1000, true), tank("DIESEL", 100, 400), tank("SILAGE_ADDITIVE", 0, 150) } })
        mate("B", { tanks = { tank("SILAGE_ADDITIVE", 20, 150), tank("WHEAT", 0, 10000) } })
        step(1)
        hide("A (") show("Additive 20 / 150 l (13%)") show("Wheat 0 / 10,000 l (0%)")
    """,
    "crew: an empty tank for several fill types is called empty": """
        mate("A", { tanks = { tank("UNKNOWN", 0, 18000) } })
        step(1)
        show("empty 0 / 18,000 l (0%)")
    """,
    "crew: the same fill type in several tanks is added up": """
        mate("A", { tanks = { tank("WHEAT", 5000, 10000) }, implements = { implement({ tanks = { tank("WHEAT", 3000, 10000) } }) } })
        step(1)
        show("Wheat 8,000 / 20,000 l (40%)")
    """,
    "crew: bales on the trailer have no capacity": """
        local bale = { getFillType = function() return FillType.STRAW end, getFillLevel = function() return 4000 end }
        mate("A", { spec_tensionBelts = { objectsToJoint = { { object = bale }, { object = bale } } } })
        step(1)
        show("A (10 m): |Straw 8,000 l")
        hide("/")
        assert(not isRed("Straw"))
    """,
    "crew: units of the fill types": """
        mate("A", { tanks = { tank("EGG", 120, 240) } })
        step(1)
        show("Eggs 120 / 240 (50%)")
    """,
    "crew: helpers have the name of the server and come after the players": """
        newVehicle({ helper = { title = "Anna" }, fuel = 0.5, tanks = { tank("WHEAT", 1, 1000) } })
        mate("Zoe", { tanks = { tank("WHEAT", 500, 1000) } })
        step(1)
        local text = frame()
        local zoe, anna = string.find(text, "Zoe", 1, true), string.find(text, "Helper Anna", 1, true)
        assert(zoe ~= nil and anna ~= nil and zoe < anna, text)
        setting("helpers", 0) step(1)
        hide("Anna")
    """,
    "crew: followers of Trail Me with the player in front": """
        local leader = mate("Max", {})
        leader.fmGetZiel = function() return nil end
        local first = newVehicle({ name = "First", fuel = 0.5, fmFolgtGerade = function() return true end, fmGetZiel = function() return leader end })
        newVehicle({ name = "A very long vehicle name", fuel = 0.5, tanks = { tank("WHEAT", 500, 1000) },
            fmFolgtGerade = function() return true end, fmGetZiel = function() return first end })
        step(1)
        show("A very long vehi. follows Max")
        setting("followers", 0) step(1)
        hide("follows")
    """,
    "crew: a follower whose line has no player": """
        local a = newVehicle({ name = "A", fuel = 0.5, tanks = { tank("WHEAT", 500, 1000) }, fmFolgtGerade = function() return true end })
        a.fmGetZiel = function() return a end
        step(1)
        show("A follows (10 m): ")
    """,
    "crew: low fuel and damage only as a warning": """
        mate("Full", { fuel = 0.8 })
        mate("Low", { fuel = 0.08, implements = { implement({ damage = 0.85 }) } })
        step(1)
        hide("Full") show("Diesel 8%") show("Damage 85%")
        assert(isRed("Diesel") and isRed("Damage"))
        setting("fuelAlert", 0) setting("damageAlert", 0) step(1)
        hide("Low")
    """,
    "crew: time until the tank is full": """
        local wheat = tank("WHEAT", 1000, 10000)
        mate("A", { tanks = { wheat } })
        step(10)
        hide("full in")
        for _ = 1, 60 do wheat.fillLevel = wheat.fillLevel + 20 step(1) end
        show("full in 7 min")
        step(35)
        hide("full in")
        for _ = 1, 20 do wheat.fillLevel = wheat.fillLevel - 100 step(1) end
        hide("full in") hide("empty in")
    """,
    "crew: time until the seeds are used up, also with coarse steps": """
        local seeds = tank("SEEDS", 1000, 1000)
        mate("A", { tanks = { seeds } })
        for i = 1, 60 do if i % 5 == 0 then seeds.fillLevel = seeds.fillLevel - 10 end step(1) end
        assert(has("empty in 7 min") or has("empty in 8 min"), frame())
        setting("remainingTime", 0) step(1)
        hide("empty in")
    """,
    "crew: one vehicle per frame and the list changes at once": """
        local numRead, collect = 0, CargoCollector.collect
        CargoCollector.collect = function(...) numRead = numRead + 1 return collect(...) end
        for i = 1, 12 do mate("P" .. i, { tanks = { tank("WHEAT", 500, 1000) } }) end
        local last = 0
        for _ = 1, 200 do
            step(0.016)
            assert(numRead - last <= 1, "several vehicles in one frame")
            last = numRead
            assert(#CrewList.entries == 0 or #CrewList.entries == 12)
        end
        assert(#CrewList.entries == 12)
    """,
    "crew: a vehicle sold between two frames": """
        mate("A", { tanks = { tank("WHEAT", 500, 1000) } })
        local b = mate("B", { tanks = { tank("WHEAT", 500, 1000) } })
        step(0.016)
        assert(#CrewList.queue == 2)
        b.isDeleted = true
        b.childVehicles, b.rootVehicle = nil, nil
        step(0.1)
        show("A (") hide("B (")
    """,
    "crew: the last one leaves": """
        local a = mate("A", { tanks = { tank("WHEAT", 500, 1000) } })
        g_currentMission.hud.speedMeter.vehicle = nil
        step(1) show("A (")
        a.driver = nil
        step(1) hide("A (")
        assert(#boxes == 0)
    """,
    "crew bar: wraps, stays beside the clock and right of the key help": """
        g_currentMission.hud.inputHelp.visible = true
        for i = 1, 14 do mate("Player " .. i, { tanks = { tank("WHEAT", 12500, 18000) } }) end
        local info = g_currentMission.hud.gameInfoDisplay.infoBgLeft
        local limit = g_hudAnchorLeft + 345 * info.width / 10
        for lines = 1, 6 do
            setting("maxLines", lines) step(1) frame()
            local rows, names = {}, 0
            for _, box in ipairs(boxes) do
                assert(box.x + box.width <= info.x, "covers the clock")
                assert(box.x >= limit - 1e-6, "covers the key help: " .. box.x)
                rows[box.y] = true
            end
            assert(table.size(rows) == lines, table.size(rows) .. " lines instead of " .. lines)
            for _, item in ipairs(rendered) do if string.find(item.text, "Player", 1, true) then names = names + 1 end end
            assert(names >= lines)
            if names < 14 then show("+" .. (14 - names)) end
        end
    """,
    "crew bar: an entry wider than the screen": """
        local tanks = {}
        for i, name in ipairs({ "WHEAT", "SEEDS", "EGG", "STRAW", "FERTILIZER", "SILAGE_ADDITIVE" }) do tanks[i] = tank(name, 12500, 18000) end
        mate("A", { tanks = tanks })
        mate("B", { tanks = { tank("WHEAT", 1, 1000) } })
        for lines = 3, 1, -1 do
            setting("maxLines", lines) step(1) frame()
            for _, box in ipairs(boxes) do assert(box.x >= g_hudAnchorLeft - 1e-6, "leaves the screen") end
            if lines == 3 then show("Additive") show("B (") end
        end
        show("+1")
    """,
    "crew bar: texts are only measured when something has changed": """
        me({})
        mate("A", { tanks = { tank("WHEAT", 500, 1000) } })
        step(1) frame()
        local before = numMeasured
        for _ = 1, 50 do frame() end
        assert(numMeasured == before, "measured " .. (numMeasured - before))
    """,
    "own vehicle: mass with load, also when the client has not refreshed it": """
        local trailer = implement({ mass = 4, tanks = { tank("WHEAT", 10000, 18000) } })
        me({ mass = 6, implements = { trailer } })
        step(1) show("6.0 t  (|11.9 t)")
        trailer.components[1].mass = 11.9
        step(1) show("6.0 t  (|11.9 t)")
        trailer.isServer = true
        step(1) show("6.0 t  (|11.9 t)")
    """,
    "own vehicle: the own grain tank belongs to the vehicle": """
        me({ mass = 15, tanks = { tank("WHEAT", 10000, 10000) } })
        step(1) show("22.9 t") hide("(")
    """,
    "own vehicle: odometer, load, fuel and units": """
        me({})
        step(1)
        show("12.3 km") show("Load 46 %") show("200 l")
        useMiles = true
        step(1) show("7.7 mi")
        g_localPlayer.vehicle.fuelType = "ELECTRICCHARGE"
        step(1) show("200 kW")
        assert(textAlignment == RenderText.ALIGN_LEFT)
    """,
    "own vehicle: every display can be turned off": """
        me({})
        step(1)
        for id, text in pairs({ mass = "5.0 t", odometer = "12.3 km", engineLoad = "Load", fuelLevel = "200 l" }) do
            show(text) setting(id, 0) hide(text)
        end
        assert(frame() == "" and #boxes == 0)
    """,
    "own vehicle: the bar keeps to the right edge and above the screen border": """
        me({ mass = 123, implements = { implement({ mass = 234 }) } })
        local dial = g_currentMission.hud.speedMeter.speedBg
        step(1) frame()
        local right, top = 0, 0
        for _, box in ipairs(boxes) do
            right, top = math.max(right, box.x + box.width), math.max(top, box.y + box.height)
            assert(box.y >= 0.004 - 1e-9)
        end
        assert(math.abs(right - 0.9922) < 1e-6 and top <= dial.y)
        dial.y = 0.01
        frame()
        for _, box in ipairs(boxes) do assert(box.y > dial.y + dial.height) end
    """,
    "own vehicle: nothing without HUD, with a menu or on foot": """
        me({})
        mate("A", { tanks = { tank("WHEAT", 500, 1000) } })
        step(1) assert(frame() ~= "")
        isMenuOpen = true assert(frame() == "") isMenuOpen = false
        g_currentMission.hud.isVisible = false assert(frame() == "") g_currentMission.hud.isVisible = true
        g_localPlayer.vehicle = nil
        g_currentMission.hud.speedMeter.vehicle = nil
        step(1) show("A (") hide("km")
    """,
    "Farm Economy: consumption in the dial": """
        me({})
        step(1) hide("l/h")
        FS25_FarmEconomy = { DieselVerbrauch = { getAnzeige = function(vehicle)
            assert(vehicle == g_localPlayer.vehicle) return 12.4, true, "Work", "12 l/h" end } }
        step(1) show("Work  |12 l/h")
        setting("consumption", 0) hide("l/h") setting("consumption", 1)
        FS25_FarmEconomy.DieselVerbrauch.getAnzeige = function() return nil end
        step(1) hide("l/h")
    """,
    "Driving Feel: tyre pressure in the bar": """
        me({})
        local isTakenOver = false
        step(1) frame() hide("bar")
        FS25_DrivingFeel = { PressureDisplay = {
            getText = function(vehicle) assert(vehicle == g_localPlayer.vehicle) return "Tyres 0.9 bar" end,
            takeOver = function() isTakenOver = true end } }
        step(1) assert(not isTakenOver) show("Tyres 0.9 bar") assert(isTakenOver)
        setting("tyrePressure", 0) hide("bar") setting("tyrePressure", 1) show("Tyres 0.9 bar")
        FS25_DrivingFeel.PressureDisplay.getText = function() return nil end
        step(1) hide("bar") show("12.3 km")
        FS25_DrivingFeel = {}
        step(1) hide("bar") show("12.3 km")
    """,
    "beep: below 10 percent, every 30 seconds, again after refuelling": """
        local vehicle = me({ fuel = 0.11 })
        mate("A", { fuel = 0.01 })
        step(5) assert(#played == 0)
        vehicle.fuel = 0.09
        step(29) assert(#played == 1, #played) assert(played[1] == 0.7)
        step(3) assert(#played == 2)
        vehicle.fuel = 0.5 step(1) vehicle.fuel = 0.05 step(1)
        assert(#played == 3)
        setting("beepVolume", 0) step(65) assert(#played == 3)
        setting("beepVolume", 30) step(31) assert(played[#played] == 0.3)
        assert(sampleGroups[1] == AudioGroup.GUI)
    """,
    "menu: rows, colours, focus and values": """
        step(0.1)
        assert(#SettingsRows.rows == #HudSettings.LIST and #settingsLayout.elements == 2 + #HudSettings.LIST)
        assert(settingsLayout.elements[2].text == "Coworker HUD")
        FocusManager.setGui()
        for index, row in ipairs(SettingsRows.rows) do
            assert(row.box.color == (index % 2 == 1 and 1 or 2))
            assert(FocusManager.currentFocusData.idToElementMapping[row.box.focusId] == row.box)
            assert(row.definition.choices[row.option.state] == row.definition.default)
            assert(row.option.target.name == settingsPage.name)
        end
        local row = SettingsRows.rows[1]
        row.option.onClickCallback(SettingsRows, 1)
        assert(HudSettings.values.crew == 0)
        HudSettings.values.crew = 1
        InGameMenuSettingsFrame.onFrameOpen()
        assert(row.option.state == 2)
        assert(#warnings == 0)
    """,
    "menu: gives up without a menu": """
        g_gui.screenControllers = {}
        step(3)
        assert(#warnings == 1)
    """,
    "file: own folder, values survive a restart, odd values are corrected": """
        setting("distance", 0) setting("maxLines", 5)
        local path = "modSettings/FS25_CoworkerHUD/settings.xml"
        assert(files[path] ~= nil and table.size(files) == 1 and folders["modSettings/FS25_CoworkerHUD/"])
        HudSettings.values.distance, HudSettings.values.maxLines = 1, 3
        HudSettings.loadFromFile()
        assert(HudSettings.values.distance == 0 and HudSettings.values.maxLines == 5)
        files[path]["coworkerHud.maxLines"] = 99
        files[path]["coworkerHud.beepVolume"] = -7
        files[path]["coworkerHud.helpers"] = nil
        HudSettings.loadFromFile()
        assert(HudSettings.values.maxLines == 6 and HudSettings.values.beepVolume == 0 and HudSettings.values.helpers == 1)
    """,
    "console: test mode": """
        me({ tanks = { tank("WHEAT", 500, 1000) } })
        newVehicle({ fuel = 0.5, tanks = { tank("SEEDS", 500, 1000) } })
        step(1) hide("TEST") hide("Me: ")
        assert(commands.mhudTest() == "Coworker HUD test mode: on")
        step(1) show("Me: ") show("TEST")
        commands.mhudTest() step(1) hide("TEST")
    """,
    "end of the game: overlays, sound and command are gone": """
        me({ implements = { implement({}) } })
        mate("A", { tanks = { tank("WHEAT", 500, 1000) } })
        step(1) frame()
        assert(liveOverlays > 0 and liveSamples == 1)
        CoworkerHUD:deleteMap()
        assert(liveOverlays == 0 and liveSamples == 0 and commands.mhudTest == nil)
        assert(#CrewList.entries == 0 and OwnVehicle.vehicle == nil)
    """,
}


def main():
    failed = 0
    for name, code in TESTS.items():
        lua = new_game()
        try:
            lua.execute(code)
            missing = list(lua.globals().missingTexts.keys())
            assert not missing, "missing texts: %s" % missing
            print("ok   " + name)
        except (lua51.LuaError, AssertionError) as error:
            failed += 1
            print("FAIL %s\n     %s" % (name, error))

    lua = new_game(is_dedicated_server=True)
    lua.execute("""
        -- everything a server without a screen does not have
        g_localPlayer, g_gui, g_overlayManager, HUD, renderText, createSample = nil
        mate("A", { tanks = { tank("WHEAT", 500, 1000) } })
        step(2) frame()
        CoworkerHUD:deleteMap()
    """)
    if lua.eval("liveSamples == 0 and liveOverlays == 0 and next(commands) == nil and #CrewList.queue == 0"):
        print("ok   dedicated server: the mod does nothing there")
    else:
        failed += 1
        print("FAIL dedicated server")

    total = len(TESTS) + 1
    print("%d of %d tests passed%s" % (total - failed, total, " with the game scripts" if GAME else ""))
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
