-- Tell the Android launcher to show setup again on the next launch.
if love.system.getOS() ~= 'Android' then return end

local SETUP_REQUEST = 'android-port-setup.request'
local BUTTON = 'balatro_lite_setup'
local LABEL = 'Initialize Port Settings'
local PENDING_LABEL = 'Port Settings: On Restart'
-- Text nodes do not wrap. Keep both states the same height.
local EXPLANATION = {
    'Sets the screen layout and performance',
    'again on the next launch.',
}
local PENDING_EXPLANATION = {
    'Restart the app to set the layout and',
    'performance again.',
}

local function line_node(text)
    return {n = G.UIT.R, config = {align = 'cm', padding = 0}, nodes = {
        {n = G.UIT.T, config = {text = text, scale = 0.3,
            colour = G.C.UI.TEXT_LIGHT}}
    }}
end

-- Shaped like a UIBox_button -- a row holding one column -- so the menu lays
-- this out exactly as it lays out its own entries, with the explanation
-- stacked under the button rather than beside it.
local function entry_node()
    local pending = love.filesystem.getInfo(SETUP_REQUEST, 'file') ~= nil
    local column = {
        UIBox_button{
            id = BUTTON,
            label = {pending and PENDING_LABEL or LABEL},
            button = BUTTON,
            minw = 5, colour = G.C.BLUE
        },
    }
    for _, line in ipairs(pending and PENDING_EXPLANATION or EXPLANATION) do
        column[#column + 1] = line_node(line)
    end
    return {n = G.UIT.R, config = {align = 'cm'}, nodes = {
        {n = G.UIT.C, config = {align = 'cm', padding = 0.04}, nodes = column}
    }}
end

local function node_holds_button(node)
    if type(node) ~= 'table' then return false end
    if node.config and node.config.button then return true end
    if node.nodes then
        for _, child in pairs(node.nodes) do
            if node_holds_button(child) then return true end
        end
    end
    return false
end

-- The stock menu is a list of UIBox_button results sitting in one node list.
-- Rather than assume where that list is, find it -- the one with the most
-- direct children that lead to a button -- and add to it. The new entry is
-- then built and placed exactly like its neighbours, whatever the layout
-- around them turns out to be, and a menu this fails to recognise is simply
-- left alone.
local function find_button_list(node, best)
    if type(node) ~= 'table' or type(node.nodes) ~= 'table' then return best end
    local count = 0
    for _, child in pairs(node.nodes) do
        if node_holds_button(child) then count = count + 1 end
    end
    -- Two, so that a lone button in a wrapper is never mistaken for the list.
    if count >= 2 and count > (best and best.count or 0) then
        best = {list = node.nodes, count = count}
    end
    for _, child in pairs(node.nodes) do
        best = find_button_list(child, best)
    end
    return best
end

-- Neighbours in that list may be wrapped a layer deep. Match whatever shape
-- they have, so the new entry lines up with them instead of beside them.
local function shaped_like(sibling, node)
    if type(sibling) ~= 'table' or sibling.config and sibling.config.button then
        return node
    end
    if type(sibling.nodes) ~= 'table' or #sibling.nodes ~= 1 then return node end
    return {n = sibling.n, config = {align = sibling.config and sibling.config.align},
        nodes = {node}}
end

local function append_to_button_list(definition)
    local best = find_button_list(definition, nil)
    if not best then return end
    local sibling
    for _, child in pairs(best.list) do
        if node_holds_button(child) then sibling = child end
    end
    local ok, node = pcall(entry_node)
    if ok and node then
        best.list[#best.list+1] = shaped_like(sibling, node)
    end
end

-- The menu builds itself from a list of entries before any of it becomes a node
-- tree. Adding to that list is worth a little bookkeeping: the entry is then
-- built and placed by the stock code, exactly like the ones beside it. The
-- tree is only searched when this menu turns out not to be built that way.
local building_options, added_to_contents = false, false

if type(create_UIBox_generic_options) == 'function' then
    local original_generic = create_UIBox_generic_options
    function create_UIBox_generic_options(args, ...)
        if building_options and type(args) == 'table' and
           type(args.contents) == 'table' then
            local ok, node = pcall(entry_node)
            if ok and node then
                args.contents[#args.contents+1] = node
                added_to_contents = true
            end
        end
        return original_generic(args, ...)
    end
end

local function add_setup_options(build, ...)
    building_options, added_to_contents = true, false
    local ok, definition = pcall(build, ...)
    building_options = false
    if not ok then error(definition) end
    if not added_to_contents then
        pcall(append_to_button_list, definition)
    end
    return definition
end

local rebuild_options

G.FUNCS[BUTTON] = function()
    love.filesystem.write(SETUP_REQUEST, '1\n')
    -- Reopen the menu so the entry reports back, rather than looking unpressed.
    if rebuild_options then
        pcall(function()
            G.FUNCS.overlay_menu{definition = rebuild_options()}
        end)
    end
end

if type(create_UIBox_options) == 'function' then
    local original_options = create_UIBox_options
    rebuild_options = function(...)
        return add_setup_options(original_options, ...)
    end
    function create_UIBox_options(...)
        return rebuild_options(...)
    end
elseif G.UIDEF and type(G.UIDEF.options) == 'function' then
    local original_options = G.UIDEF.options
    rebuild_options = function(...)
        return add_setup_options(original_options, ...)
    end
    G.UIDEF.options = rebuild_options
end
