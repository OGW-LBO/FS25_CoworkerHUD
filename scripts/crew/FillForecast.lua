--
-- FillForecast
--
-- Estimates from the last minute when a tank is full or used up.
--
-- OGW
--

FillForecast = {}

FillForecast.SAMPLE_INTERVAL = 3000
-- Long enough to include the turns on the headland.
FillForecast.WINDOW = 60000
FillForecast.MIN_SPAN = 15000
FillForecast.IDLE_TIME = 30000
FillForecast.MAX_MINUTES = 99

-- vehicle -> fill type -> track
local tracks = setmetatable({}, { __mode = "k" })

local function restart(track, time, level)
    track.samples = { { time = time, level = level } }
    track.changeTime = time
end

local function getTrack(vehicle, fillType, time, level)
    tracks[vehicle] = tracks[vehicle] or {}
    local track = tracks[vehicle][fillType]
    if track == nil then
        track = {}
        tracks[vehicle][fillType] = track
        restart(track, time, level)
    end
    return track
end

local function addSample(track, time, level, direction)
    local samples = track.samples
    local last = samples[#samples]
    if time - last.time < FillForecast.SAMPLE_INTERVAL then
        return
    end

    local change = (level - last.level) * direction
    local isIdle = time - track.changeTime > FillForecast.IDLE_TIME
    if change < 0 or (change > 0 and isIdle) then
        restart(track, time, level)
        return
    end

    if change > 0 then
        track.changeTime = time
    end
    table.insert(samples, { time = time, level = level })
    while time - samples[1].time > FillForecast.WINDOW do
        table.remove(samples, 1)
    end
end


function FillForecast.reset()
    tracks = setmetatable({}, { __mode = "k" })
end

--- Returns the minutes until a load is full or a supply is used up, or nil when nothing is moving.
function FillForecast.getMinutes(vehicle, row, time)
    if row.percent == nil then
        return nil
    end

    local direction = row.isSupply and -1 or 1
    local track = getTrack(vehicle, row.fillType, time, row.level)
    addSample(track, time, row.level, direction)

    local first, last = track.samples[1], track.samples[#track.samples]
    local span = last.time - first.time
    local change = (last.level - first.level) * direction
    if span < FillForecast.MIN_SPAN or change <= 0 or time - track.changeTime > FillForecast.IDLE_TIME then
        return nil
    end

    local remaining = row.isSupply and row.level or row.capacity - row.level
    local minutes = math.ceil(remaining / (change / span) / 60000)
    if minutes < 1 or minutes > FillForecast.MAX_MINUTES then
        return nil
    end
    return minutes
end
