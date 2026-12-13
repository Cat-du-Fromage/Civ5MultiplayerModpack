-- Supersettler: one turn of fast exploration, then a normal Settler.
-- Keep the listener active: a later free Settler may also be converted by SQL.
local iSuperSettler = GameInfoTypes.UNIT_SUPERSETTLER
local iNormalSettler = GameInfoTypes.UNIT_SETTLER
local iSettlerAI = GameInfoTypes.UNITAI_SETTLE

local function RemoveSuperSettlers(iPlayer)
    if Game.GetElapsedGameTurns() < 1 then
        return
    end
    if not (iSuperSettler and iNormalSettler and iSettlerAI) then
        return
    end
    local pPlayer = Players[iPlayer]
    if not pPlayer or not pPlayer:IsAlive() then
        return
    end

    -- Snapshot matches before editing the player's unit list, so two or more
    -- starting settlers are all processed even if Kill mutates the iterator.
    local superSettlers = {}
    for unit in pPlayer:Units() do
        if unit:GetUnitType() == iSuperSettler then
            superSettlers[#superSettlers + 1] = unit
        end
    end

    for _, unit in ipairs(superSettlers) do
        local pSettler = pPlayer:InitUnit(iNormalSettler, unit:GetX(), unit:GetY(), iSettlerAI, unit:GetFacingDirection())
        if pSettler then
            if unit:IsEmbarked() then
                pSettler:SetEmbarked(true)
            end
            unit:Kill(false, -1)
        end
    end
end

GameEvents.PlayerDoTurn.Add(RemoveSuperSettlers)
