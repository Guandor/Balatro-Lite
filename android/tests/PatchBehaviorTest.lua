-- From the root of an extracted BalatroPatcherSmokeTest output, run
-- luajit /path/to/PatchBehaviorTest.lua
-- Use the game's classes with a minimal run state and a stub renderer.
local layout = io.open('balatro_lite/small_screen.lua', 'r')
local small = layout ~= nil or package.preload['balatro_lite/small_screen'] ~= nil
if layout then layout:close() end
local function noop() end
love = {graphics = {setDefaultFilter = noop}}
Game, UIElement, Sprite, UIBox, Card_Character = {}, {}, {}, {}, {}
for _, name in ipairs({'engine/object', 'engine/node', 'engine/moveable', 'engine/event',
    'engine/particles', 'engine/text', 'blind', 'card', 'cardarea'}) do require(name) end

G = {
    TILESIZE = 20, TILESCALE = 3, CARD_W = 1.4, CARD_H = 1.9, HIGHLIGHT_H = 0.2, SPEEDFACTOR = 1,
    TIMERS = {REAL = 0, TOTAL = 0}, FRAMES = {MOVE = 0}, SETTINGS = {paused = false, GRAPHICS = {}, GAMESPEED = 1},
    GAME = {max_jokers = 0, modifiers = {}, round_resets = {ante = 1},
        starting_params = {ante_scaling = 1}, current_round = {}},
    ARGS = {spin = {}}, C = {RED = {}, BLACK = {}}, jokers = {cards = {}}, playing_cards = {}, FUNCS = {}, UIDEF = {},
    I = {NODE = {}, POPUP = {}, MOVEABLE = {}, CARD = {}}, MOVEABLES = {},
    ROOM = {T = {w = 20}}, STAGE = 1, STAGES = {RUN = 1}, STAGE_OBJECTS = {{}},
    CONTROLLER = setmetatable({}, {__index = function() return {} end}),
    exp_times = {xy = 0.4, r = 0.4, scale = 0.4, max_vel = 2},
}
G.E_MANAGER = EventManager()
G.HUD_blind = {get_UIE_by_ID = function() return {config = {object = {pop_out = noop}}} end,
    recalculate = noop, alignment = {offset = {}}}
function get_blind_amount() return 300 end
number_format = tostring
function remove_all(t) for _, obj in pairs(t) do obj:remove() end end
function pseudorandom_element(list) return list[math.random(#list)] end
check_for_unlock = noop

require('balatro_lite/android_config')
G.SETTINGS.reduced_motion = G.BALATRO_LITE_PERF_OPTIMIZATIONS
if small then require('balatro_lite/small_screen') end
require('balatro_lite/perf')

local dt = 1/60
local function frame()
    G.TIMERS.REAL = G.TIMERS.REAL + dt
    G.TIMERS.TOTAL = G.TIMERS.REAL
    G.FRAMES.MOVE = G.FRAMES.MOVE + 1
    G.E_MANAGER:update(dt)
    for _, obj in pairs(G.MOVEABLES) do
        if obj.FRAME.MOVE < G.FRAMES.MOVE then obj:move(dt) end
    end
    for _, obj in pairs(G.MOVEABLES) do obj:update(dt) end
end

-- Only a drained defeat burst may be removed. Other emitters stay active.
local blind = setmetatable({set_text = noop, change_colour = noop, juice_up = noop, update = noop}, Blind)
Moveable.init(blind, 0, 0, 3, 3)
local active = Particles(0, 0, 1, 1, {timer = 0.015, lifespan = 1, colours = {G.C.RED}})
for i = 1, 60 do
    blind.name, blind.dollars = 'Small Blind', 3
    blind:defeat(true)
    local burst = blind.children.particles
    for f = 1, 180 do
        frame()
        if f == 45 then assert(burst.max == 0 and #burst.particles > 0 and not burst.REMOVED) end
    end
    assert(burst.REMOVED and not blind.children.particles and #blind.children == 0)
    assert(#G.MOVEABLES == 2 and #G.I.MOVEABLE == 1 and #active.particles >= 65)
end
active:remove()
blind:remove()

-- Simulate LÖVE Text handles to catch churn, stale digits and double releases.
utf8 = {chars = function(s) return s:gmatch('()(%d)') end}
local created, released = 0, 0
function love.graphics.newText(font, char)
    created = created + 1
    return {
        char = char, getFont = function() return font end,
        set = function(self, value) self.char = value end,
        release = function(self)
            assert(not self.released)
            self.released = true
            released = released + 1
        end,
    }
end
local font = {FONT = {getWidth = function() return 50 end, getHeight = function() return 100 end},
    FONTSCALE = 1, TEXT_HEIGHT_SCALE = 1, TEXT_OFFSET = {x = 0, y = 0}}
local score = {value = '123456'}
local label = DynaText({font = font, string = {{ref_table = score, ref_value = 'value'}}})
score.value = '199999'
label:update_text()
assert(created == 6 and label.strings[1].letters[2].letter.char == '9')
score.value = '321'
label:update_text()
assert(created == 6 and released == 3)
label:remove()
assert(released == 6)

-- Keep Card:init and the real move/update loop, without loading any sprite sheets.
function Card:set_sprites()
    self.children.back = {VT = {}, hard_set_T = noop, remove = noop}
    self.children.center = {VT = {}, hard_set_T = noop, remove = noop}
end
function Card:set_ability(center)
    self.ability = center
    self:set_sprites()
end
Card.set_base, Card.set_cost = noop, noop
local function pile(kind)
    return setmetatable({config = {type = kind}, T = {x = 2, y = 2, w = 1.5, h = 2.2},
        children = {}, shuffle_amt = 0, shadow_parrallax = {x = 1, y = -1}, cards = {}}, CardArea)
end
G.deck, G.discard = pile('deck'), pile('discard')
for i = 1, 52 do
    local c = Card(0, 0, G.CARD_W, G.CARD_H, {}, {name = 'Base Card', set = 'Default'})
    c.area = i <= 26 and G.deck or G.discard
    table.insert(c.area.cards, c)
    c.facing, c.sprite_facing = 'back', 'back'
end
local function settle()
    G.deck:align_cards()
    G.discard:align_cards()
    frame()
end
for i = 1, 500 do settle() end

assert(#G.MOVEABLES == 52)
for _, c in ipairs(G.I.CARD) do assert(c.STATIONARY and not c.children.shadow) end
local c, d = G.deck.cards[1], G.discard.cards[1]
local updates = 0
function Card:update_alert() updates = updates + 1 end
d.ability.perma_debuff = true
settle()
assert(updates == 0 and d.debuff)
for _, state in ipairs({c.states.hover, c.states.drag, c.states.focus}) do
    state.is = true
    c:update(dt)
    state.is = false
end
c.pinch.x = true
c:update(dt)
c.pinch.x = false
assert(updates == 4)
c.children.focused_ui = {remove = noop}
c:update(dt)
assert(not c.children.focused_ui)
local oldX, oldY = c.T.x, d.T.y
G.deck.cards[1], G.deck.cards[2] = G.deck.cards[2], c
G.discard.T.y = G.discard.T.y + 1
settle()
assert(c.T.x ~= oldX and math.abs(d.T.y - oldY - 1) < 0.0001)
for i = 1, 120 do settle() end
G.deck.shuffle_amt = 0.5
G.deck:align_cards()
assert(G.deck.cards[1].T.r ~= 0)
G.deck.shuffle_amt = 0
G.deck:align_cards()
assert(G.deck.cards[1].T.r == 0)
c:flip()
c.VT.w = 0
c:update(dt)
assert(c.sprite_facing == 'front' and not c.pinch.x)

c.area, c.facing, c.sprite_facing = {config = {view_deck = true}}, 'front', 'front'
c.STATIONARY = true
updates = 0
c:update(dt)
c.ability.set = 'Enhanced'
c:update(dt)
assert(updates == 0)
c.ability.set, c.sticker_run = 'Joker', true
c:update(dt)
c.ability.set = 'Default'
G.STATE, G.STATES, G.hand = 1, {}, pile('hand')
c:set_card_area(G.hand)
c:update(dt)
assert(updates == 2)
assert(c.T.w == G.CARD_W * (small and 1.25 or 1))
c:set_card_area(G.discard)
assert(c.T.w == G.CARD_W and c.T.h == G.CARD_H)

-- CardArea:load bypasses emplace. Both paths must preserve the same proportions.
local w, h = G.CARD_W, G.CARD_H
G.P_CARDS, G.P_CENTERS = {}, {c_base = {set = 'Default'}}
for name, dims in pairs({
    Joker = {w, h}, ['Half Joker'] = {w, h/1.7}, Photograph = {w, h/1.2},
    ['Square Joker'] = {w, w}, ['Wee Joker'] = {w*0.7, h*0.7},
}) do
    local center = {name = name, set = 'Joker'}
    G.P_CENTERS[name] = center
    G.jokers = pile('joker')
    G.jokers.card_w = w
    local saved = {save_fields = {center = name}, ability = center, facing = 'front'}
    G.jokers:load({config = {type = 'joker', card_limit = 5, temp_limit = 5}, cards = {saved}})
    G.jokers:emplace(Card(0, 0, dims[1], dims[2], {}, center))
    assert(#G.jokers.cards == 2)
    for _, card in ipairs(G.jokers.cards) do
        assert(not card.children.shadow)
        local scale = small and 0.95 or 1
        for pass = 1, 2 do
            assert(math.abs(card.T.w - dims[1]*scale) < 0.0001, name)
            assert(math.abs(card.T.h - dims[2]*scale) < 0.0001, name)
            card:set_card_area(G.jokers)
        end
    end
end
print('Behavior checks passed', small and 'small' or 'original', G.BALATRO_LITE_PERF_OPTIMIZATIONS)
