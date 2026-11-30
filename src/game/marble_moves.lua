-- game/marble_moves.lua  (Global script)
-- Who may pick up marbles. Off your turn you can't move marbles (the host can switch that with !freemove on|off),
-- but you can still hover them to see distances and handle your cards - TTS's own "disable interactions" would
-- also kill hovering, so it stays off and pick-ups are checked here instead (Global onPlayerAction /
-- onObjectPickedUp both call pickUpAllowed; it holds every pick-up rule, cards included). The host can always move marbles (to fix mistakes), and before the game starts anything goes.

TURN_FREE_MOVE = TURN_FREE_MOVE or false

-- May this player NOT pick up marbles right now?
function turnMarbleMoveBlocked(player_color)
    if TURN_FREE_MOVE or not (TURN_STATE and TURN_STATE.active) then return false end
    local p = Player[player_color]
    if p and p.host then return false end
    local cols = PLAYER_COLORS[Global.getVar("num_players")] or {}
    local cur = cols[TURN_STATE.seat]
    if cur == player_color and not botIsBot(cur) then return false end
    return true
end

-- Does a pick-up include a marble (or one of easy play's click targets)?
function actionTargetsMarble(targets)
    for _, o in ipairs(targets or {}) do
        if o and (o.tag == "Checker" or easyIsMarker(o)) then return true end
    end
    return false
end

------------------------------------------------------------------------
-- Every pick-up goes through here (Global onPlayerAction before it happens, onObjectPickedUp after).
------------------------------------------------------------------------
local function warn(color, text) broadcastToColor(text, color, { 1, 0.8, 0.3 }) end

-- May `color` pick these up? Returns false to refuse. Clicks that easy play uses (a glowing marble or spot) are
-- refused too: the click picks it, nothing is carried.
--   cards: not someone else's (game/cards_played.lua cardTouchBlocked); click to play notes where a card was lifted
--   marbles: easy play's click, then the off-turn block
function pickUpAllowed(color, targets)
    for _, o in ipairs(targets or {}) do
        if o and (o.tag == "Card" or o.tag == "Deck") then
            local ok, why = pcall(cardTouchBlocked, color, o)
            if ok and why then warn(color, why .. " - hands off!"); return false end
            if o.tag == "Card" then pcall(easyCardLifted, color, o) end
        end
    end
    if actionTargetsMarble(targets) then
        local ok, used = pcall(easyOnPickUp, { color = color }, targets)
        if ok and used then return false end
        if turnMarbleMoveBlocked(color) then
            warn(color, "Not your turn - you can't move marbles right now (hover them to see distances)")
            return false
        end
    end
    return true
end

-- a refused pick-up that TTS had already done: let go and put it back where it was picked up
local function putBack(obj)
    pcall(function() obj.drop() end)
    local origin = obj.getTable("origin_position")
    if origin then obj.setPositionSmooth({ origin.x, origin.y + 0.75, origin.z }, false, true) end
end

-- Something was picked up. With TTS versions that send onPlayerAction this was already allowed; without it this is
-- the only check. Then what a pick-up records:
--   a card: who holds it (taking it back off the play zone, cards_played.lua) and whose it is when it lands
--   a marble: that it's carried, and where from (an illegal move goes back there, game/bonks.lua)
function pickedUp(color, obj)
    if not obj then return end
    if (obj.tag == "Checker" or easyIsMarker(obj) or obj.tag == "Card" or obj.tag == "Deck") and not pickUpAllowed(color, { obj }) then
        putBack(obj)
        return
    end
    if obj.tag == "Card" then
        obj.setVar("held_by", color)
        obj.setVar("last_player_color", color)
    elseif obj.tag == "Checker" then
        obj.setVar("picked_up", true)
        recordMarbleOrigin(obj)
    end
end
