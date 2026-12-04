local sourceRoot = arg[1] or "."
local function noop() end
local globalObject = {}
local modules = {
    ["Kdm/Util/Check"] = setmetatable({}, {
        __index = function() return function() return true end end,
    }),
    ["Kdm/Util/Grid"] = { Is = function() return true end },
    ["Kdm/Log"] = { ForModule = function() return { Debugf = noop } end },
}
local environment = setmetatable({
    GLOBAL_OBJECT = globalObject,
    require = function(name) return modules[name] or {} end,
}, { __index = _G })

local function loadModule(path)
    local file = assert(io.open(sourceRoot .. "/" .. path))
    local source = file:read("*a")
    file:close()
    source = source:gsub(" != ", " ~= ")
    return assert(load(source, path, "t", environment))()
end

local Overlay = loadModule("Util/Overlay.ttslua")
local buttons = {}
local carrier = {
    createButton = function(button) buttons[#buttons + 1] = button end,
    clearButtons = function() buttons = {} end,
    positionToLocal = function() return { x = 0, y = 0, z = 0 } end,
}
local grid = {
    Cols = function() return 9 end,
    Rows = function() return 9 end,
    ColRow = function() return 4, 4 end,
    XZ = function(_, x, z) return x, z end,
    Object = function() return { positionToWorld = function(position) return position end } end,
}
local overlay = Overlay.Create({ object = carrier, grid = grid, height = 1 })
local color = { r = 0, g = 0, b = 0, a = 1 }
overlay:Show({}, 1, 3, color)
assert(#buttons > 1, "preview should create multiple rectangles")
for _, button in ipairs(buttons) do
    assert(button.function_owner == globalObject, "rectangle callback must be owned by Global")
    assert(type(environment[button.click_function]) == "function", "rectangle callback must exist in Global")
    environment[button.click_function]()
end

local exported = loadModule("Showdown.ttslua")
local _, showdown = debug.getupvalue(exported.Init, 1)
assert(showdown and showdown.OnObjectDrop, "could not locate showdown event handlers")
showdown.overlay = overlay
local figurine = {
    getGMNotes = function() return "Minion Figurine" end,
    getGUID = function() return "123456" end,
    getName = function() return "Missing minion" end,
    getPosition = function() return {} end,
}
showdown.minionsByName = {}
showdown.ShowMovementPreview(figurine, 1, 3, color)
showdown.OnObjectDrop(nil, { getGMNotes = function() return "" end })
assert(#buttons > 0, "dropping another object must preserve the current preview")
showdown.OnObjectDrop(nil, figurine)
assert(#buttons == 0, "dropping the preview owner must clear every rectangle even if its data is missing")
assert(showdown.overlayFigurine == nil, "drop must release the preview owner")
showdown.ShowMovementPreview(figurine, 1, 3, color)
showdown.HideMovementPreview(figurine)
assert(#buttons == 0 and showdown.overlayFigurine == nil, "destroying the preview owner must clear the preview")
print("Movement overlay regression checks passed")
