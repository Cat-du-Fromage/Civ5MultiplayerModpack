-- Jar_VolcanoesFunctions.lua
-- Author: Jarcast
-- DateCreated: 4/10/2024 12:29:02 AM
--==========================================================================================================================
-- UTILITIES
--==========================================================================================================================
-- Keep helper functions local to avoid overriding other mods.
-------------------------------------------------------------------------------------------------------------------------
local function Jar_GetCommunityOption(optionType, defaultValue)
    for row in GameInfo.Community() do
        if row.Type == optionType then
            return tonumber(row.Value) or defaultValue
        end
    end
    return defaultValue
end
--==========================================================================================================================
-- FUNCTIONS
--==========================================================================================================================
local tAllowedFeatures = {}
tAllowedFeatures[-1] = true
tAllowedFeatures[GameInfoTypes.FEATURE_JUNGLE] = true
tAllowedFeatures[GameInfoTypes.FEATURE_MARSH] = true
tAllowedFeatures[GameInfoTypes.FEATURE_FOREST] = true
tAllowedFeatures[GameInfoTypes.FEATURE_FLOOD_PLAINS] = true

function Jar_ObsidianWorksResourceSpawn(iPlayer, iCity, iBuildingType, bGold, bFaithOrCulture)
	local pPlayer = Players[iPlayer];
	if not pPlayer or not pPlayer:IsAlive() then return end
    if iBuildingType ~= GameInfoTypes.BUILDING_OBSIDIAN_WORKS then return end
    local pCity = pPlayer:GetCityByID(iCity)
	if pCity then
		for i = 0, pCity:GetNumCityPlots() - 1, 1 do
			local pPlot = pCity:GetCityIndexPlot(i)
			if pPlot and Map.PlotDistance(pCity:GetX(), pCity:GetY(), pPlot:GetX(), pPlot:GetY()) <= 3
            and (pPlot:GetOwner() == iPlayer or pPlot:GetOwner() == -1)
            and pPlot:GetResourceType() == -1 and pPlot:GetImprovementType() == -1
            and GameInfoTypes.RESOURCE_OBSIDIAN and pPlot:CanHaveResource(GameInfoTypes.RESOURCE_OBSIDIAN, true)
			and tAllowedFeatures[pPlot:GetFeatureType()] and (not pPlot:IsWater()) and (not pPlot:IsMountain()) and (not pPlot:IsCity()) then
				pPlot:SetResourceType(GameInfoTypes.RESOURCE_OBSIDIAN, 1)
				break
			end
		end
	end
end
GameEvents.CityConstructed.Add(Jar_ObsidianWorksResourceSpawn)

local tVolcanoFeatures = {}
for row in GameInfo.Features("IsVolcano=1") do
	tVolcanoFeatures[row.ID] = true
end

function Jar_Tongariro_CityCanConstruct(playerID, cityID, buildingType)
	local pPlayer = Players[playerID]
	if buildingType == GameInfoTypes.BUILDING_JAR_TONGARIRO then
        if not pPlayer or not pPlayer:IsAlive() then return false end
        local pCity = pPlayer:GetCityByID(cityID)
        if not pCity then return false end
		local iFlora = 0
		local iVolcano = 0
		for cityPlot = 1, pCity:GetNumCityPlots() - 1, 1 do
			local pPlot = pCity:GetCityIndexPlot(cityPlot)
			if pPlot and pPlot:GetOwner() == playerID then
				if pPlot:GetFeatureType() == GameInfoTypes.FEATURE_FOREST or pPlot:GetFeatureType() == GameInfoTypes.FEATURE_JUNGLE then
					iFlora = iFlora +1
				end
				if tVolcanoFeatures[pPlot:GetFeatureType()] then
					iVolcano = iVolcano +1
				end
			end
		end
		if iFlora>0 and iVolcano>0 then return true end
		return false
	end
	return true
end
GameEvents.CityCanConstruct.Add(Jar_Tongariro_CityCanConstruct)

local iFVolcano = GameInfoTypes.FEATURE_JAR_VOLCANO
local iEruption = GameInfoTypes.IMPROVEMENT_JAR_ERUPTION

function Jar_PompeiiWonderDummyPolicy(iPlayer, iCity, iBuilding, bIncludeGold, bIncludeFaithOrCulture)
	local pPlayer = Players[iPlayer]	
	if not pPlayer or not pPlayer:IsAlive() then return end
	if iBuilding ~= GameInfoTypes.BUILDING_JAR_POMPEII then return end
	if not pPlayer:HasPolicy(GameInfoTypes.POLICY_JAR_POMPEII) then
		pPlayer:GrantPolicy(GameInfoTypes.POLICY_JAR_POMPEII, true)
	end	
end
GameEvents.CityConstructed.Add(Jar_PompeiiWonderDummyPolicy)

function Jar_TongariroWonderDummyPolicy(iPlayer, iCity, iBuilding, bIncludeGold, bIncludeFaithOrCulture)
	local pPlayer = Players[iPlayer]	
	if not pPlayer or not pPlayer:IsAlive() then return end
	if iBuilding ~= GameInfoTypes.BUILDING_JAR_TONGARIRO then return end
	if not pPlayer:HasPolicy(GameInfoTypes.POLICY_JAR_TONGARIRO) then
		pPlayer:GrantPolicy(GameInfoTypes.POLICY_JAR_TONGARIRO, true)
	end	
end
GameEvents.CityConstructed.Add(Jar_TongariroWonderDummyPolicy)

-- A wonder's free dummy policy belongs to its current owner, even after capture,
-- liberation or city transfer. The original construction-only handlers did not
-- revoke it from the former owner or grant it to the new one.
local tWonderPolicies = {
    { GameInfoTypes.BUILDING_JAR_POMPEII, GameInfoTypes.POLICY_JAR_POMPEII },
    { GameInfoTypes.BUILDING_JAR_TONGARIRO, GameInfoTypes.POLICY_JAR_TONGARIRO }
}
function Jar_SyncWonderPolicies(iPlayer)
    local pPlayer = Players[iPlayer]
    if not pPlayer or not pPlayer:IsAlive() or pPlayer:IsMinorCiv() or pPlayer:IsBarbarian() then return end
    for _, pair in ipairs(tWonderPolicies) do
        local buildingID, policyID = pair[1], pair[2]
        if buildingID and policyID then
            local bOwnsWonder = false
            for pCity in pPlayer:Cities() do
                if pCity:IsHasBuilding(buildingID) then
                    bOwnsWonder = true
                    break
                end
            end
            if bOwnsWonder and not pPlayer:HasPolicy(policyID) then
                pPlayer:GrantPolicy(policyID, true)
            elseif not bOwnsWonder and pPlayer:HasPolicy(policyID) then
                pPlayer:RevokePolicy(policyID)
            end
        end
    end
end
GameEvents.PlayerDoTurn.Add(Jar_SyncWonderPolicies)

--==========================================================================================================================
-- VOLCANO PLACEMENT ON MAP
--==========================================================================================================================
local MinDistanceVolcanoes = math.max(1, Jar_GetCommunityOption("JAR_VOLCANOES_MINDISTANCE", 12))

function Jar_Volcano_Adjustments(iPlayer)
    local pPlayer = Players[iPlayer]
    if not pPlayer or not pPlayer:IsAlive() then return end
    -- Once per game turn, on the first alive player's turn. "Once per Lua session" or "when the script loads" would
    -- change the map only on the computer that has just joined or reloaded (desync in multiplayer).
    for i = 0, iPlayer - 1 do
        if Players[i]:IsAlive() then return end
    end
    if Game.GetElapsedGameTurns() < 1 then return end
	if Game.GetElapsedGameTurns() >= 1 then
		for iPlot = 0, Map.GetNumPlots() - 1 do
			local pPlot = Map.GetPlotByIndex(iPlot)
			if pPlot and pPlot:GetImprovementType() == iEruption and pPlot:GetFeatureType() == -1 then
				pPlot:SetFeatureType(iFVolcano)
			end
			if pPlot and pPlot:GetFeatureType() == iFVolcano and pPlot:GetImprovementType() == -1 and pPlot:IsMountain() then
				pPlot:SetImprovementType(iEruption)
			end
			if pPlot and pPlot:GetFeatureType() == GameInfoTypes.FEATURE_JAR_VOLCANO_P then
				pPlot:SetTerrainType(TerrainTypes.TERRAIN_MOUNTAIN, false, true)
				pPlot:SetPlotType(PlotTypes.PLOT_MOUNTAIN);
				pPlot:SetFeatureType(-1)
				pPlot:SetFeatureType(iFVolcano)
                pPlot:SetImprovementType(iEruption)
			end
		end
	end
end
GameEvents.PlayerDoTurn.Add(Jar_Volcano_Adjustments)

function Jar_PlaceVolcanoes()
	local tVolcanoPlots = {}
	for plotLoop = Map.GetNumPlots() - 1, 0, -1 do
		local pPlot = Map.GetPlotByIndex(plotLoop)
		local bMount = pPlot and pPlot:IsMountain() and pPlot:GetFeatureType() == -1
		if bMount and pPlot:GetResourceType()== -1 and pPlot:GetImprovementType() == -1 and not pPlot:IsUnit() then
			local CanPlace = true
			local iAdjacentLand = 0			
            -- Check if distance is far enough from other volcanoes
            for k, PlVplot in ipairs(tVolcanoPlots) do
                if Map.PlotDistance(pPlot:GetX(), pPlot:GetY(), PlVplot:GetX(), PlVplot:GetY()) < MinDistanceVolcanoes then
                   CanPlace = false
                    break
                end
            end
			if CanPlace then
				for direction = 0, DirectionTypes.NUM_DIRECTION_TYPES - 1, 1 do
					local pAdjacentPlot = Map.PlotDirection(pPlot:GetX(), pPlot:GetY(), direction)
					if pAdjacentPlot and not pAdjacentPlot:IsWater() then
						iAdjacentLand = iAdjacentLand +1
					end
				end			
				if iAdjacentLand >2 then
					table.insert(tVolcanoPlots, pPlot)
				end
			end
		end		
	end
	for plotLoop = Map.GetNumPlots() - 1, 0, -1 do
		local pPlot = Map.GetPlotByIndex(plotLoop)
		local bHill= pPlot and pPlot:IsHills() and tAllowedFeatures[pPlot:GetFeatureType()]
		if bHill and pPlot:GetResourceType()== -1 and pPlot:GetImprovementType() == -1 and not pPlot:IsUnit() then
			local CanPlace = true
			local iAdjacentLand = 0			
            -- Check if distance is far enough from other volcanoes
            for k, PlVplot in ipairs(tVolcanoPlots) do
                if Map.PlotDistance(pPlot:GetX(), pPlot:GetY(), PlVplot:GetX(), PlVplot:GetY()) < MinDistanceVolcanoes then
                   CanPlace = false
                    break
                end
            end
			if CanPlace then
				for direction = 0, DirectionTypes.NUM_DIRECTION_TYPES - 1, 1 do
					local pAdjacentPlot = Map.PlotDirection(pPlot:GetX(), pPlot:GetY(), direction)
					if pAdjacentPlot and not pAdjacentPlot:IsWater() then
						iAdjacentLand = iAdjacentLand +1
					end
				end			
				if iAdjacentLand >2 then
					table.insert(tVolcanoPlots, pPlot)
				end
			end
		end		
	end
	for k, v in ipairs(tVolcanoPlots) do
		if v:IsMountain() then
            v:SetImprovementType(iEruption)
            v:SetFeatureType(iFVolcano)
		elseif v:IsHills() then
			v:SetFeatureType(GameInfoTypes.FEATURE_JAR_VOLCANO_P)
		end
		print(k .. ") Volcano placed: " .. v:GetX() .. ", " .. v:GetY() )
		
		for direction = 0, DirectionTypes.NUM_DIRECTION_TYPES - 1, 1 do
			local pAdjacentPlot = Map.PlotDirection(v:GetX(), v:GetY(), direction)
			if pAdjacentPlot and (not pAdjacentPlot:IsWater()) and (not pAdjacentPlot:IsMountain()) and pAdjacentPlot:GetFeatureType() ~= iFVolcano then
				Game.SetPlotExtraYield(pAdjacentPlot:GetX(), pAdjacentPlot:GetY(), GameInfo.Yields.YIELD_FOOD.ID, 1 )				
			end
		end		
	end
end

function Initialize()
	-- Decide from the synchronized map and not from Modding.OpenSaveData, which belongs to each computer:
	-- a player who joins without this data would place the volcanoes a second time, for himself only.
	if Game.GetElapsedGameTurns() > 0 then return end
	for iPlot = 0, Map.GetNumPlots() - 1 do
		local pPlot = Map.GetPlotByIndex(iPlot)
		local eFeature = pPlot:GetFeatureType()
		-- On turn 0 a volcano placed on a mountain only has its improvement: its feature comes back on turn 1
		if eFeature == iFVolcano or eFeature == GameInfoTypes.FEATURE_JAR_VOLCANO_P or pPlot:GetImprovementType() == iEruption then return end
	end
	Jar_PlaceVolcanoes();
end
Initialize();

function Jar_VolcanoEruption(iPlayer, iCityID, iEvent)
	local pPlayer = Players[iPlayer]
	if not pPlayer or not pPlayer:IsAlive() then return end
    if iEvent ~= GameInfoTypes.CITY_EVENT_JAR_VOLCANO_1 and iEvent ~= GameInfoTypes.CITY_EVENT_JAR_VOLCANO_2 then return end
    local pCity = pPlayer:GetCityByID(iCityID)
    if not pCity then return end
	for i = 0, pCity:GetNumCityPlots() - 1, 1 do
			local pPlot = pCity:GetCityIndexPlot(i)
			if pPlot and (pPlot:GetFeatureType() == iFVolcano or pPlot:GetImprovementType() == iEruption) then
				for direction = 0, DirectionTypes.NUM_DIRECTION_TYPES - 1, 1 do
					local pAdjacentPlot = Map.PlotDirection(pPlot:GetX(), pPlot:GetY(), direction)
					if pAdjacentPlot and pAdjacentPlot:GetImprovementType() >= 0
                        and pAdjacentPlot:GetImprovementType() ~= iEruption and not pAdjacentPlot:IsCity() then
						pAdjacentPlot:SetImprovementPillaged(true)			
					end
				end
				break
			end
		end
end
GameEvents.CityEventActivated.Add(Jar_VolcanoEruption)
---------------------------------------------------------
print("Volcanoes functions done!")
--======================================================================================================================
--======================================================================================================================