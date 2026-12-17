-- Velo Andreas: docked bike sharing for GTA San Andreas (single player), MoonLoader script.
-- Bikes stand at stations with visible docks. Getting on rents a bike, getting off at a free dock returns it.
-- Late-return fine, cyclist-city mode, move/create/delete stations in game. English first, Deutsch eingebaut.
-- Language: moonloader/config/velo_andreas.ini  ->  language=en  (or de)
-- Not yet tested in every situation, please report problems.

script_name("Velo Andreas")
script_version("2.1")

---------------------------------------------------------------- Einstellungen
local BIKE_MODEL     = 481      -- BMX-Platz, dort liegt das Leihrad-Modell
local UNLOCK_FEE     = 1        -- $ einmalig beim Ausleihen
local FEE_PER_TICK   = 1        -- $ pro Abrechnungstakt
local TICK_SECONDS   = 30       -- Laenge eines Takts in Sekunden
local LOST_FEE       = 15       -- $ wenn das Rad zerstoert oder weit weg zurueckgelassen wird
local ABANDON_FEE    = 10       -- $ wenn du absteigst und das Rad nicht rechtzeitig an einer Station zurueckgibst
local ABANDON_SECONDS= 120      -- s Frist nach dem Absteigen (Warnung 30 s vorher)
local LOST_DISTANCE  = 300      -- m: so weit darf man sich vom geliehenen Rad entfernen
local LOST_SECONDS   = 60       -- s: so lange, bevor es als verloren gilt
local SPAWN_DISTANCE = 120      -- m: ab hier werden die Raeder einer Station erzeugt
local DESPAWN_DIST   = 180      -- m: ab hier werden sie wieder entfernt
local DOCK_SPACING   = 0.95     -- m Abstand zwischen zwei Stellplaetzen
local RETURN_RADIUS  = 2.2      -- m: so nah muss das Rad an einem freien Stellplatz stehen
local KEY_NEW        = 0x78     -- F9: neue Station an der eigenen Position anlegen
local KEY_DELETE     = 0x79     -- F10: naechstgelegene Station loeschen (max. 15 m)
local KEY_MOVE       = 0x77     -- F8: naechstgelegene Station (max. 15 m) hierher verschieben
local DOCK_MODEL     = 1215     -- Spielobjekt als Dock-Pfosten (bollard)
local TERMINAL_MODEL = 1216     -- Spielobjekt als Terminal (Telefonzelle)
local DOCK_POST_AHEAD= 0.95     -- m: Pfosten liegt so weit vor dem Vorderrad
local PROP_Z         = 0.0      -- m: Hoehenkorrektur der Objekte (falls sie schweben/einsinken)

-- Startstationen (Koordinaten grob geschaetzt; mit F9/F10 im Spiel anpassen).
-- name, x, y, z, Blickrichtung in Grad, Stellplaetze
local DEFAULT_STATIONS = {
    {"Grove Street",    2488.0, -1668.0, 13.3,   0, 4},
    {"Unity Station",   1754.0, -1894.0, 13.5, 270, 6},
    {"Pershing Square", 1481.0, -1742.0, 13.5,   0, 6},
    {"Idlewood",        2096.0, -1806.0, 13.5,  90, 4},
}

---------------------------------------------------------------- Zustand
local stations = {}      -- {name,x,y,z,heading,slots, docks = {[i] = {has = bool, car = handle|nil}}, blip, spawned}
local rental = nil       -- {car, started, lastTick, paid, lostSince}
local font = nil
local helpShown = false

local function ped()    return PLAYER_PED or playerPed end
local function player() return PLAYER_HANDLE or playerHandle end

-- Ruft eine Spielfunktion nur auf, wenn es sie gibt, und faengt Fehler ab.
local function try(name, ...)
    local f = _G[name]
    if type(f) ~= "function" then return nil end
    local res = { pcall(f, ...) }
    if not res[1] then return nil end
    return res[2], res[3], res[4]
end

local function dist(x1, y1, z1, x2, y2, z2)
    local dx, dy, dz = x1 - x2, y1 - y2, z1 - z2
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function msg(text, ms)
    printStringNow(text, ms or 4000)
end

---------------------------------------------------------------- Languages (English first)
local STRINGS = {
    en = {
        no_money   = "~r~Bike share: not enough money ($%d to unlock)",
        unlocked   = "~g~Bike unlocked.~w~ $%d + $%d per %d s. Return it at any station.",
        returned   = "~g~Bike returned~w~ at %s. Time %d:%02d, cost $%d",
        destroyed  = "~r~Bike destroyed.~w~ Fee $%d",
        warn       = "~y~Bike not returned!~w~ 30 s left until the fine ($%d). Bring it to a station.",
        abandoned  = "~r~Bike not returned.~w~ Fine $%d on top of $%d",
        left       = "~r~Bike left behind.~w~ Recovery fee $%d",
        label      = "BIKE SHARE  %s\n%d bikes  |  %d docks free",
        hud        = "Bike  %d:%02d   $%d",
        already    = "~y~You already have a rental bike. Return it first.",
        help       = "Bike station: getting on rents the bike. To return it, get off at a free dock of any station.",
        moved      = "~g~Station moved:~w~ %s",
        created    = "~g~New bike-share station created~w~ (5 docks, across your view direction)",
        deleted    = "~y~Station deleted:~w~ %s",
        station    = "Station %d",
    },
    de = {
        no_money   = "~r~Leihrad: nicht genug Geld ($%d zum Entsperren)",
        unlocked   = "~g~Leihrad entsperrt.~w~ $%d + $%d je %d s. Rueckgabe an jeder Station.",
        returned   = "~g~Leihrad zurueckgegeben~w~ an %s. Dauer %d:%02d, Kosten $%d",
        destroyed  = "~r~Leihrad zerstoert.~w~ Gebuehr $%d",
        warn       = "~y~Leihrad nicht abgegeben!~w~ Noch 30 s bis zur Strafe ($%d). Bring es an eine Station.",
        abandoned  = "~r~Leihrad nicht zurueckgegeben.~w~ Strafe $%d zusaetzlich zu $%d",
        left       = "~r~Leihrad zurueckgelassen.~w~ Abholgebuehr $%d",
        label      = "LEIHRAD  %s\n%d Raeder  |  %d Plaetze frei",
        hud        = "Leihrad  %d:%02d   $%d",
        already    = "~y~Du hast schon ein Leihrad. Erst zurueckgeben.",
        help       = "Leihrad-Station: Aufsteigen leiht das Rad aus. Zurueckgeben: an einem freien Platz einer Station absteigen.",
        moved      = "~g~Station verschoben:~w~ %s",
        created    = "~g~Neue Leihrad-Station angelegt~w~ (5 Plaetze, quer zu deiner Blickrichtung)",
        deleted    = "~y~Station geloescht:~w~ %s",
        station    = "Station %d",
    },
}
local lang = "en"

local function loadLanguage()
    local dir = getWorkingDirectory() .. "\\config"
    try("createDirectory", dir)
    local path = dir .. "\\velo_andreas.ini"
    local f = io.open(path, "r")
    if f then
        local text = f:read("*a") or ""
        f:close()
        local l = text:match("language%s*=%s*(%a+)")
        if l and STRINGS[l:lower()] then lang = l:lower() end
    else
        f = io.open(path, "w")
        if f then f:write("; Velo Andreas settings\nlanguage=en   ; en or de\n"); f:close() end
    end
end

local function L(key, ...)
    local t = STRINGS[lang][key] or STRINGS.en[key] or key
    if select("#", ...) > 0 then return string.format(t, ...) end
    return t
end

---------------------------------------------------------------- Stationen laden/speichern
local function configPath()
    local dir = getWorkingDirectory() .. "\\config"
    try("createDirectory", dir)
    return dir .. "\\leihrad_stationen.txt"
end

local function addStation(name, x, y, z, heading, slots)
    local st = { name = name, x = x, y = y, z = z, heading = heading, slots = slots, docks = {}, spawned = false }
    for i = 1, slots do st.docks[i] = { has = true, car = nil } end
    st.docks[slots].has = false                     -- ein Platz bleibt frei, damit man zurueckgeben kann
    stations[#stations + 1] = st
    return st
end

local function saveStations()
    local f = io.open(configPath(), "w")
    if not f then return end
    for _, st in ipairs(stations) do
        f:write(string.format("%s;%.2f;%.2f;%.2f;%.1f;%d\n", st.name, st.x, st.y, st.z, st.heading, st.slots))
    end
    f:close()
end

local function loadStations()
    local f = io.open(configPath(), "r")
    if f then
        for line in f:lines() do
            local name, x, y, z, h, n = line:match("^([^;]+);([^;]+);([^;]+);([^;]+);([^;]+);([^;]+)$")
            if name and tonumber(x) and tonumber(n) then
                addStation(name, tonumber(x), tonumber(y), tonumber(z), tonumber(h), math.max(2, math.floor(tonumber(n))))
            end
        end
        f:close()
    end
    if #stations == 0 then
        for _, d in ipairs(DEFAULT_STATIONS) do addStation(d[1], d[2], d[3], d[4], d[5], d[6]) end
        saveStations()
    end
end

---------------------------------------------------------------- Stellplaetze
local function dockPosition(st, i)
    local h = math.rad(st.heading)
    local rx, ry = math.cos(h), math.sin(h)                  -- nach rechts, quer zur Blickrichtung
    local off = (i - (st.slots + 1) / 2) * DOCK_SPACING
    return st.x + rx * off, st.y + ry * off, st.z
end

local function groundZ(x, y, z)
    local g = try("getGroundZFor3dCoord", x, y, z + 3.0)
    if type(g) == "number" and g > -90 and math.abs(g - z) < 6 then return g end
    return z
end

local function spawnProps(st)
    st.props = {}
    requestModel(DOCK_MODEL)
    requestModel(TERMINAL_MODEL)
    loadAllModelsNow()
    local h = math.rad(st.heading)
    local fx, fy = -math.sin(h), math.cos(h)                 -- Blickrichtung der Raeder
    local rx, ry = math.cos(h), math.sin(h)
    for i = 1, st.slots do
        local x, y, z = dockPosition(st, i)
        z = groundZ(x, y, z)
        local o = try("createObject", DOCK_MODEL, x + fx * DOCK_POST_AHEAD, y + fy * DOCK_POST_AHEAD, z + PROP_Z)
        if o then try("setObjectHeading", o, st.heading); st.props[#st.props + 1] = o end
    end
    local off = (st.slots / 2 + 0.9) * DOCK_SPACING            -- Terminal am rechten Ende der Reihe
    local tx, ty = st.x + rx * off, st.y + ry * off
    local o = try("createObject", TERMINAL_MODEL, tx, ty, groundZ(tx, ty, st.z) + PROP_Z)
    if o then try("setObjectHeading", o, st.heading + 180); st.props[#st.props + 1] = o end
    try("markModelAsNoLongerNeeded", DOCK_MODEL)
    try("markModelAsNoLongerNeeded", TERMINAL_MODEL)
end

local function removeProps(st)
    for _, o in ipairs(st.props or {}) do try("deleteObject", o) end
    st.props = nil
end

local function spawnStation(st)
    spawnProps(st)
    requestModel(BIKE_MODEL)
    loadAllModelsNow()
    for i, dock in ipairs(st.docks) do
        if dock.has and not dock.car then
            local x, y, z = dockPosition(st, i)
            z = groundZ(x, y, z)
            local car = createCar(BIKE_MODEL, x, y, z + 0.5)
            setCarHeading(car, st.heading)
            dock.car = car
        end
    end
    try("markModelAsNoLongerNeeded", BIKE_MODEL)
    st.spawned = true
end

local function despawnStation(st)
    removeProps(st)
    for _, dock in ipairs(st.docks) do
        if dock.car then
            if doesVehicleExist(dock.car) and not isCharInCar(ped(), dock.car) then deleteCar(dock.car) end
            dock.car = nil
        end
    end
    st.spawned = false
end

local function refreshBlip(st)
    if not st.blip then
        st.blip = try("addBlipForCoord", st.x, st.y, st.z)
        if st.blip then
            try("changeBlipColour", st.blip, 2)
            try("changeBlipScale", st.blip, 2)
        end
    end
end

local function removeStation(index)
    local st = stations[index]
    despawnStation(st)
    if st.blip then try("removeBlip", st.blip) end
    table.remove(stations, index)
end

local function nearestStation(x, y, z)
    local best, bestD, bestI = nil, 1e9, nil
    for i, st in ipairs(stations) do
        local d = dist(x, y, z, st.x, st.y, st.z)
        if d < bestD then best, bestD, bestI = st, d, i end
    end
    return best, bestD, bestI
end

---------------------------------------------------------------- Ausleihen / Rueckgabe
local function startRental(st, dock)
    local money = getPlayerMoney(player())
    if money < UNLOCK_FEE then
        msg(L("no_money", UNLOCK_FEE))
        try("taskLeaveCar", ped(), dock.car)
        return
    end
    givePlayerMoney(player(), -UNLOCK_FEE)
    rental = { car = dock.car, started = os.clock(), lastTick = os.clock(), paid = UNLOCK_FEE, lostSince = nil }
    dock.car, dock.has = nil, false
    msg(L("unlocked", UNLOCK_FEE, FEE_PER_TICK, TICK_SECONDS), 6000)
end

local function endRental(text)
    rental = nil
    msg(text, 6000)
end

local function tryReturn()
    local bx, by, bz = getCarCoordinates(rental.car)
    for _, st in ipairs(stations) do
        if dist(bx, by, bz, st.x, st.y, st.z) < st.slots * DOCK_SPACING + 4 then
            for i, dock in ipairs(st.docks) do
                if not dock.has then
                    local x, y, z = dockPosition(st, i)
                    if dist(bx, by, bz, x, y, bz) < RETURN_RADIUS then
                        z = groundZ(x, y, z)
                        try("setCarCoordinates", rental.car, x, y, z + 0.3)
                        setCarHeading(rental.car, st.heading)
                        dock.has, dock.car = true, rental.car
                        local secs = math.floor(os.clock() - rental.started)
                        endRental(L("returned", st.name, math.floor(secs / 60), secs % 60, rental.paid))
                        return true
                    end
                end
            end
        end
    end
    return false
end

local function updateRental()
    local car = rental.car
    if not doesVehicleExist(car) or isCarDead(car) then
        givePlayerMoney(player(), -LOST_FEE)
        endRental(L("destroyed", LOST_FEE))
        return
    end
    local now = os.clock()
    while now - rental.lastTick >= TICK_SECONDS do            -- Zeittakt abrechnen
        rental.lastTick = rental.lastTick + TICK_SECONDS
        givePlayerMoney(player(), -FEE_PER_TICK)
        rental.paid = rental.paid + FEE_PER_TICK
    end
    if isCharInCar(ped(), car) then
        rental.lostSince, rental.offSince, rental.warned = nil, nil, false
        return
    end
    if tryReturn() then return end                           -- abgestiegen: steht es an einem freien Platz?
    rental.offSince = rental.offSince or now                  -- Frist laeuft ab dem Absteigen
    local left = ABANDON_SECONDS - (now - rental.offSince)
    if left < 30 and not rental.warned then
        rental.warned = true
        msg(L("warn", ABANDON_FEE), 5000)
    end
    if left <= 0 then
        givePlayerMoney(player(), -ABANDON_FEE)
        if doesVehicleExist(car) then deleteCar(car) end
        endRental(L("abandoned", ABANDON_FEE, rental.paid))
        return
    end
    local px, py, pz = getCharCoordinates(ped())
    local bx, by, bz = getCarCoordinates(car)
    if dist(px, py, pz, bx, by, bz) > LOST_DISTANCE then
        rental.lostSince = rental.lostSince or now
        if now - rental.lostSince > LOST_SECONDS then
            givePlayerMoney(player(), -LOST_FEE)
            deleteCar(car)
            endRental(L("left", LOST_FEE))
        end
    else
        rental.lostSince = nil
    end
end

---------------------------------------------------------------- Anzeige
local function drawLabels(px, py, pz)
    if not font then return end
    for _, st in ipairs(stations) do
        local d = dist(px, py, pz, st.x, st.y, st.z)
        if d < 40 then
            local free, bikes = 0, 0
            for _, dock in ipairs(st.docks) do if dock.has then bikes = bikes + 1 else free = free + 1 end end
            local onScreen = try("isPointOnScreen", st.x, st.y, st.z + 1.6, 1.0)
            if onScreen then
                local sx, sy = try("convert3DCoordsToScreen", st.x, st.y, st.z + 1.6)
                if sx and sy then
                    try("renderFontDrawText", font, L("label", st.name, bikes, free), sx - 90, sy, 0xFFFFFFFF)
                end
            end
        end
    end
    if rental then
        local secs = math.floor(os.clock() - rental.started)
        local w, h = try("getScreenResolution")
        if w and h then
            try("renderFontDrawText", font, L("hud", math.floor(secs / 60), secs % 60, rental.paid), w - 260, h * 0.32, 0xFF00E0C0)
        end
    end
end

---------------------------------------------------------------- Fahrradstadt (Radfahrer + weniger Autos)
local CITY_MODE        = true   -- false = ausschalten
local CYCLISTS_MAX     = 6      -- so viele Radfahrer gleichzeitig in der Naehe
local CITY_CAR_DENSITY = 0.55   -- 1.0 = normal, kleiner = weniger Autoverkehr
local CYCLIST_MODELS   = { 481, 509, 510 }
local cyclists = {}             -- { car=, ped= }
local nextCityTick = 0

local function removeCyclist(c)
    pcall(function()
        if c.ped and doesCharExist(c.ped) then deleteChar(c.ped) end
        if c.car and doesVehicleExist(c.car) then deleteCar(c.car) end
    end)
end

local function spawnCyclist(px, py, pz)
    local ang, r = math.random() * 2 * math.pi, 70 + math.random() * 60
    local x, y, z = try("getClosestCarNode", px + math.cos(ang) * r, py + math.sin(ang) * r, pz)
    if not (x and y and z) then return end
    if try("isPointOnScreen", x, y, z, 3.0) then return end   -- nie vor den Augen auftauchen lassen
    local model = CYCLIST_MODELS[math.random(#CYCLIST_MODELS)]
    local ok, c = pcall(function()
        requestModel(model)
        loadAllModelsNow()
        local car = createCar(model, x, y, z + 0.5)
        local p = createRandomCharAsDriver(car)
        pcall(taskCarDriveWander, p, car, 8.0, 2)
        markModelAsNoLongerNeeded(model)
        return { car = car, ped = p }
    end)
    if ok and c then cyclists[#cyclists + 1] = c end
end

local function updateCity(px, py, pz)
    local now = os.clock()
    if now < nextCityTick then return end
    nextCityTick = now + 2
    try("setCarDensityMultiplier", CITY_CAR_DENSITY)
    for i = #cyclists, 1, -1 do
        local c = cyclists[i]
        local gone = not (c.car and doesVehicleExist(c.car))
        if not gone then
            local cx, cy, cz = getCarCoordinates(c.car)
            if dist(px, py, pz, cx, cy, cz) > 220 then removeCyclist(c); gone = true end
        end
        if gone then table.remove(cyclists, i) end
    end
    if #cyclists < CYCLISTS_MAX then spawnCyclist(px, py, pz) end
end

---------------------------------------------------------------- Hauptschleife
function main()
    while not isPlayerPlaying(player()) do wait(500) end
    loadLanguage()
    loadStations()
    font = try("renderCreateFont", "Arial", 10, 5)
    for _, st in ipairs(stations) do refreshBlip(st) end

    while true do
        wait(0)
        if isPlayerPlaying(player()) then
            local px, py, pz = getCharCoordinates(ped())

            -- Stationen in der Naehe mit Raedern bestuecken, entfernte wieder leeren
            for _, st in ipairs(stations) do
                local d = dist(px, py, pz, st.x, st.y, st.z)
                if not st.spawned and d < SPAWN_DISTANCE then spawnStation(st)
                elseif st.spawned and d > DESPAWN_DIST then despawnStation(st) end

                if st.spawned then
                    for _, dock in ipairs(st.docks) do
                        if dock.car then
                            if not doesVehicleExist(dock.car) then
                                dock.car, dock.has = nil, false                    -- geklaut oder zerstoert
                            elseif not rental and isCharInCar(ped(), dock.car) then
                                startRental(st, dock)
                            elseif rental and isCharInCar(ped(), dock.car) then
                                msg(L("already"))
                                try("taskLeaveCar", ped(), dock.car)
                            end
                        end
                    end
                    if d < 8 and not helpShown and not rental then
                        helpShown = true
                        try("printHelpString", L("help"))
                    end
                end
            end

            if rental then updateRental() end
            if CITY_MODE then updateCity(px, py, pz) end
            drawLabels(px, py, pz)

            if wasKeyPressed(KEY_MOVE) and not isCharInAnyCar(ped()) then
                local st, d = nearestStation(px, py, pz)
                if st and d < 15 then
                    despawnStation(st)
                    st.x, st.y, st.z = px, py, pz - 1.0
                    st.heading = try("getCharHeading", ped()) or st.heading
                    if st.blip then try("removeBlip", st.blip); st.blip = nil end
                    refreshBlip(st)
                    saveStations()
                    msg(L("moved", st.name))
                end
            end

            -- Stationen im Spiel bearbeiten
            if wasKeyPressed(KEY_NEW) and not isCharInAnyCar(ped()) then
                local heading = try("getCharHeading", ped()) or 0
                local st = addStation(L("station", #stations + 1), px, py, pz - 1.0, heading, 5)
                refreshBlip(st)
                saveStations()
                msg(L("created"))
            end
            if wasKeyPressed(KEY_DELETE) then
                local st, d, index = nearestStation(px, py, pz)
                if st and d < 15 then
                    local name = st.name
                    removeStation(index)
                    saveStations()
                    msg(L("deleted", name))
                end
            end
        end
    end
end
