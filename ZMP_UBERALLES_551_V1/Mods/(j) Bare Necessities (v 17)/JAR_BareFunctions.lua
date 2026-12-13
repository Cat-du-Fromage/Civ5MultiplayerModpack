-- JPE_Functions
-- Author: Jarcast
-- DateCreated: 02/09/2023 5:51:48 PM
--==========================================================================================================================
-- INCLUDES
--==========================================================================================================================
include("FLuaVector.lua")
--==========================================================================================================================
-- GLOBALS
--==========================================================================================================================
----------------------------------------------------------------------------------------------------------------------------
--==========================================================================================================================
-- UTILITIES
--==========================================================================================================================
-- UTILITIES
----------------------------------------------------------------------------------------------------------------------------
-- GetRandom
function GetRandom(lower, upper)
    return Game.Rand((upper + 1) - lower, "") + lower
end
-------------------------------------------------------------------------------------------------------------------------
function IsInteger(n)
  return n==math.floor(n)
end
--==========================================================================================================================
-- UNIQUE FUNCTIONS
--==========================================================================================================================
-- GLOBALS
--------------------------------------------------------------------------------------------------------------------------
local iResJade = GameInfoTypes.RESOURCE_JADE

local function IsJadeAvailable()
    -- Le décompte peut changer en cours de partie (autres mods/placement de ressources).
    return iResJade ~= nil and iResJade >= 0 and Map.GetNumResources(iResJade) > 0
end
--========================================================================================================================
-- FUNCTIONS
--========================================================================================================================
function Jar_CanConstructLianghzu(ePlayer, eCity, eBuilding)
    if eBuilding ~= GameInfoTypes.BUILDING_LIANGZHU then
        return true
    end
    local pPlayer = Players[ePlayer]
    if not pPlayer or not pPlayer:IsAlive() then
        return false
    end
    local pCity = pPlayer:GetCityByID(eCity)
    return pCity ~= nil and IsJadeAvailable()
end
GameEvents.CityCanConstruct.Add(Jar_CanConstructLianghzu)

local tAllowedFeatures = {}
tAllowedFeatures[-1] = true
tAllowedFeatures[GameInfoTypes.FEATURE_JUNGLE] = true
tAllowedFeatures[GameInfoTypes.FEATURE_MARSH] = true
tAllowedFeatures[GameInfoTypes.FEATURE_FOREST] = true
--tAllowedFeatures[GameInfoTypes.FEATURE_FLOOD_PLAINS] = true

function Jar_LianghzuJade(iPlayer, iCity, iBuildingType, bGold, bFaithOrCulture)
    if iBuildingType ~= GameInfoTypes.BUILDING_LIANGZHU or iResJade == nil or iResJade < 0 then
        return
    end
    local pPlayer = Players[iPlayer]
    if not pPlayer or not pPlayer:IsAlive() then
        return
    end
    local pCity = pPlayer:GetCityByID(iCity)
    if not pCity then
        return
    end

    local resourcesLeft = 2
    for i = 0, pCity:GetNumCityPlots() - 1 do
        if resourcesLeft <= 0 then
            break
        end
        local pPlot = pCity:GetCityIndexPlot(i)
        -- Les indices éloignés ou les cases absentes ne garantissent pas un objet Plot.
        if pPlot and Map.PlotDistance(pCity:GetX(), pCity:GetY(), pPlot:GetX(), pPlot:GetY()) <= 3 then
            local owner = pPlot:GetOwner()
            if (owner == iPlayer or owner == -1)
                and pPlot:GetImprovementType() == -1
                and not pPlot:IsMountain() and not pPlot:IsCity() and not pPlot:IsWater()
                and pPlot:GetResourceType(-1) == -1
                and tAllowedFeatures[pPlot:GetFeatureType()] then
                pPlot:SetResourceType(iResJade, 1)
                if owner == -1 then
                    pPlot:SetOwner(iPlayer, iCity, true, true)
                end
                resourcesLeft = resourcesLeft - 1
            end
        end
    end
end
GameEvents.CityConstructed.Add(Jar_LianghzuJade)
---------------------------------------------------------
print("Jarcast's Bare Necessities functions loaded")
print("Number of Jade on map for Liangzhu: " .. (iResJade and Map.GetNumResources(iResJade) or 0))
--======================================================================================================================
--======================================================================================================================
