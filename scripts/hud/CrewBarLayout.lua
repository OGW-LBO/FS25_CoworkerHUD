--
-- CrewBarLayout
--
-- Distributes the entries of the crew bar over its lines. An entry that does not fit starts a new line,
-- one that is wider than a whole line is continued on the next one.
--
-- OGW
--

CrewBarLayout = {}

CrewBarLayout.KIND_TITLE = 1
CrewBarLayout.KIND_TEXT = 2
CrewBarLayout.KIND_WARNING = 3


local function addPiece(pieces, text, kind, textSize)
    local piece = { text = text, kind = kind, width = getTextWidth(textSize, text) }
    table.insert(pieces, piece)
    return piece.width
end

local function measureEntry(entry, textSize)
    local pieces = {}
    local width = addPiece(pieces, entry.title .. ": ", CrewBarLayout.KIND_TITLE, textSize)
    for index, part in ipairs(entry.parts) do
        local text = index < #entry.parts and part.text .. ", " or part.text
        local kind = part.isWarning and CrewBarLayout.KIND_WARNING or CrewBarLayout.KIND_TEXT
        width = width + addPiece(pieces, text, kind, textSize)
    end
    return pieces, width
end

-- A line is made of its pieces with their offsets, so drawing only has to add the position.
local function newLine(lines)
    local line = { width = 0, pieces = {}, separators = {} }
    table.insert(lines, line)
    return line
end

local function placePiece(line, piece)
    piece.x = line.width
    line.width = line.width + piece.width
    table.insert(line.pieces, piece)
end

-- Removes pieces until the text fits, the first entry of a line keeps at least its title.
local function placeRemainder(line, numHidden, textSize, gap, maxWidth)
    local text = string.format("+%d", numHidden)
    local piece = { text = text, kind = CrewBarLayout.KIND_TITLE, width = getTextWidth(textSize, text) }
    while #line.pieces > 1 and line.width + gap + piece.width > maxWidth do
        line.width = table.remove(line.pieces).x
    end
    line.width = line.width + gap
    placePiece(line, piece)
end

-- Returns the line the entry ends on, the title always stays together with the first part.
local function placeEntry(lines, pieces, maxWidth, maxLines)
    local line = lines[#lines]
    for index, piece in ipairs(pieces) do
        if index > 2 and line.width + piece.width > maxWidth then
            if #lines == maxLines then
                return line
            end
            line = newLine(lines)
        end
        placePiece(line, piece)
    end
    return line
end


--- Returns the lines. Entries that need more than maxLines are only counted at the end.
function CrewBarLayout.create(entries, textSize, gap, maxWidth, maxLines)
    local lines = {}
    local remainderWidth = gap + getTextWidth(textSize, "+99")
    local line = newLine(lines)

    for index, entry in ipairs(entries) do
        local pieces, width = measureEntry(entry, textSize)
        if #line.pieces > 0 then
            local isLastLine = #lines == maxLines
            local reserved = isLastLine and index < #entries and remainderWidth or 0
            if line.width + 2 * gap + width + reserved <= maxWidth then
                table.insert(line.separators, line.width + gap)
                line.width = line.width + 2 * gap
            elseif isLastLine then
                placeRemainder(line, #entries - index + 1, textSize, gap, maxWidth)
                return lines
            else
                line = newLine(lines)
            end
        end
        line = placeEntry(lines, pieces, maxWidth, maxLines)
    end
    return lines
end
