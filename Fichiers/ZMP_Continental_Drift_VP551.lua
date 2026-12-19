--[[--------------------------------------------------------------------------

-- Continental Drift map script --

Based on 'Tectonic' by Haftetavenscrap, James Barrows and N.Core
  Credits:
- Haftetavenscrap		- Original creator of the map script
  (Jibbles on Steam)
- James Barrows			- A (very) small part of the code is based on Small Continents Deluxe (v 100)
- N.Core				- Added map ratio selector, size modifier, rift width option, arctic ocean width option,
						  start placement method, more options for existing custom options for gradual adjustment,
						  balancing the map to be kinder to smaller sizes by generate more land and fewer islands,
						  and the opposite for larger sizes.
- axatin				- Rewrote plate type assignment algorithm to make the amount of land less random. Added the
						  option to have two meridional ocean rifts. Reduced map sizes, sizes are now closer to the
						  standard map sizes. Fixed size modifier being applied to both axes ('120%' size mod would
						  increase the map size by 144%). Added option 'Land Cohesion', influencing how plates are
						  clustered. Added custom code for atoll and lake generation (lake code based on 'Random
						  Scandinavia'). Reduced amount of land in polar regions. Additional minor tweaks. 

Generates a varied map based on global tectonics.
Maps are similar to a combination of Fractal, Small Continents, Archipelago, with added tectonic elements like mountain belts and rift zones.


--]]
------------------------------------------------------------------------------
-- TUNING: bonus resources added by Even More Resources, in % of the mod's own amount.
-- One entry per value of the map option "Extra Resources".
local MOD_BONUS_PERCENT = {45, 60, 100};
local MOD_BONUS_DEFAULT = 2;
-- Map option "Regional Luxuries", value Near: path length from the capital, by land and coast.
local REGIONAL_LUXURY_MAX_DISTANCE = 15;
-- Near also prefers plots far from the other capitals: {closest rival, how much closer we must be}, safest first.
local REGIONAL_LUXURY_SAFETY = {{20, 10}, {14, 5}, {9, 3}, {7, 1}};
------------------------------------------------------------------------------
include("MapGenerator");
include("FractalWorld");
include("FeatureGenerator");
include("TerrainGenerator");

------------------------------------------------------------------------------

function GetMapScriptInfo()
	local	world_age,
			temperature,
			rainfall,
			sea_level,
			resources,
			islands,
			plate_motion,
			continents,
			land,
			plates_set,
			map_ratio,
			size_mod,
			ocean_rifts,
			arctic_width,
			coastalStarts,
			startPlacement,
			cityStatePlacement,
			modBonusAmount,
			regionalLuxuries = GetCoreMapOptions()
	return {
		Name = "Continental Drift - ZMP Scattered (VP 5.5.1)",
		Description = "Tectonic world with scattered starts and city-states, and regional luxuries reachable without crossing the ocean. Requires Vox Populi 5.5.1.",
		IsAdvancedMap = false,
		SupportsMultiplayer = true,
		IconIndex = 5,
		SortIndex = 1,
		CustomOptions = {
			world_age,
			temperature,
			rainfall,
			sea_level,
			resources,
			islands,
			plate_motion,
			continents,
			land,
			plates_set,
			map_ratio,
			size_mod,
			ocean_rifts,
			arctic_width,
			coastalStarts,
			startPlacement,
			cityStatePlacement,
			modBonusAmount,
			regionalLuxuries
		},
	};
end

function GetCoreMapOptions()
	-- Keep slot 1 contiguous: Continental Drift does not use World Age.
	-- VP 5.5.1 scans CustomOptions with ipairs to find the rainfall option.
	local world_age = {
		Name = "TXT_KEY_MAP_OPTION_WORLD_AGE",
		Description = "Continental Drift uses tectonic settings instead of World Age.",
		Values = {"Tectonic (fixed)"},
		DefaultValue = 1,
		SortPriority = -83,
	};
	--[[ All options have a default SortPriority of 0. Lower values will be shown above
	higher values. Negative integers are valid. So the Core Map Options, which should 
	always be at the top of the list, are getting negative values from -99 to -95. Note
	that any set of options with identical SortPriority will be sorted alphabetically. ]]--
	local map_ratio = {
		Name = "TXT_KEY_MAP_OPTION_MAP_RATIO_VP",
		Values = {
			"TXT_KEY_MAP_OPTION_SQUARED_VP",
			"TXT_KEY_MAP_OPTION_SQUARISH_VP",
			"TXT_KEY_MAP_OPTION_RECTANGULAR_VP",
			"TXT_KEY_MAP_OPTION_WIDE_RECTANGULAR_VP",
			"TXT_KEY_MAP_OPTION_RECTILINEAR_VP",
			"TXT_KEY_MAP_OPTION_RANDOM",
		},
		DefaultValue = 3, --3,
		SortPriority = -99,
	};
	local size_mod = {
		Name = "TXT_KEY_MAP_OPTION_SIZE_MODIFIER_VP",
		Description = "TXT_KEY_MAP_OPTION_SIZE_MODIFIER_HELP_VP",
		Values = {
			"TXT_KEY_MAP_OPTION_SIZE_80_VP",
			"TXT_KEY_MAP_OPTION_SIZE_85_VP",
			"TXT_KEY_MAP_OPTION_SIZE_90_VP",
			"TXT_KEY_MAP_OPTION_SIZE_95_VP",
			"TXT_KEY_MAP_OPTION_SIZE_100_VP",
			"TXT_KEY_MAP_OPTION_SIZE_105_VP",
			"TXT_KEY_MAP_OPTION_SIZE_110_VP",
			"TXT_KEY_MAP_OPTION_SIZE_115_VP",
			"TXT_KEY_MAP_OPTION_SIZE_120_VP",
			"TXT_KEY_MAP_OPTION_RANDOM",
		},
		DefaultValue = 	5, --5,
		SortPriority = -98,
	};
	local temperature = {
		Name = "TXT_KEY_MAP_OPTION_TEMPERATURE",
		Values = {
			"TXT_KEY_MAP_OPTION_COOL",
			"TXT_KEY_MAP_OPTION_TEMPERATE",
			"TXT_KEY_MAP_OPTION_HOT",
			"TXT_KEY_MAP_OPTION_RANDOM",
		},
		DefaultValue = 2, --2,
		SortPriority = -97,
	};
	local rainfall = {
		Name = "TXT_KEY_MAP_OPTION_RAINFALL",
		Values = {
			"TXT_KEY_MAP_OPTION_ARID",
			"TXT_KEY_MAP_OPTION_NORMAL",
			"TXT_KEY_MAP_OPTION_WET",
			"TXT_KEY_MAP_OPTION_RANDOM",
		},
		DefaultValue = 2, --2,
		SortPriority = -96,
	};
	local sea_level = {
		Name = "TXT_KEY_MAP_OPTION_SEA_LEVEL",
		Values = {
			"TXT_KEY_MAP_OPTION_SHALLOW_VP",
			"TXT_KEY_MAP_OPTION_LOW",
			"TXT_KEY_MAP_OPTION_MEDIUM",
			"TXT_KEY_MAP_OPTION_HIGH",
			"TXT_KEY_MAP_OPTION_EXTREME_VP",
			"TXT_KEY_MAP_OPTION_RANDOM",
		},
		DefaultValue = 3, --3,
		SortPriority = -95,
	};
	local ocean_rifts = {
		Name = "TXT_KEY_MAP_OPTION_OCEAN_RIFTS_VP",
		Description = "TXT_KEY_MAP_OPTION_OCEAN_RIFTS_HELP_VP",
		Values = {
			"TXT_KEY_MAP_NO",
			"TXT_KEY_MAP_YES",
			"TXT_KEY_MAP_OPTION_RANDOM",
		},
		DefaultValue = 2, --2,
		SortPriority = -94,
	};
	local arctic_width = {
		Name = "TXT_KEY_MAP_OPTION_ARCTIC_OCEAN_WIDTH_VP",
		Description = "TXT_KEY_MAP_OPTION_ARCTIC_OCEAN_WIDTH_HELP_VP",
		Values = {
			"TXT_KEY_MAP_OPTION_NARROW_VP",
			"TXT_KEY_MAP_OPTION_NORMAL",
			"TXT_KEY_MAP_OPTION_WIDE_VP",
			"TXT_KEY_MAP_OPTION_RANDOM",
		},
		DefaultValue = 2, --2,
		SortPriority = -93,
	};
	local resources = {
		Name = "TXT_KEY_MAP_OPTION_RESOURCES",
		Values = {
			"TXT_KEY_MAP_OPTION_SPARSE",
			"TXT_KEY_MAP_OPTION_STANDARD",
			"TXT_KEY_MAP_OPTION_ABUNDANT",
			"TXT_KEY_MAP_OPTION_LEGENDARY_START",
			"TXT_KEY_MAP_OPTION_STRATEGIC_BALANCE",
			"TXT_KEY_MAP_OPTION_RANDOM",
		},
		DefaultValue = 2, --2,
		SortPriority = -92,
	};
	local islands = {
		Name = "TXT_KEY_MAP_OPTION_ISLANDS",
		Description = "TXT_KEY_MAP_OPTION_ISLANDS_HELP_VP",
		Values = {
			"TXT_KEY_MAP_OPTION_NONE_VP",
			"TXT_KEY_MAP_OPTION_FEW_VP",
			"TXT_KEY_MAP_OPTION_SCATTERED",
			"TXT_KEY_MAP_OPTION_STANDARD",
			"TXT_KEY_MAP_OPTION_MORE_VP",
			"TXT_KEY_MAP_OPTION_ABUNDANT",
			"TXT_KEY_MAP_OPTION_RANDOM",
		},
		DefaultValue = 4, --4,
		SortPriority = -91,
	};
	local plate_motion = {
		Name = "TXT_KEY_MAP_OPTION_PLATE_MOTION_VP",
		Description = "TXT_KEY_MAP_OPTION_PLATE_MOTION_HELP_VP",
		Values = {
			"TXT_KEY_MAP_OPTION_SLOW_VP",
			"TXT_KEY_MAP_OPTION_AVERAGE_VP",
			"TXT_KEY_MAP_OPTION_FAST_VP",
			"TXT_KEY_MAP_OPTION_RAMMING_SPEED_VP",
			"TXT_KEY_MAP_OPTION_RANDOM",
		},
		DefaultValue = 2, --2,
		SortPriority = -90,
	};
	local continents = {
		Name = "TXT_KEY_MAP_OPTION_CONTINENTS_VP",
		Description = "TXT_KEY_MAP_OPTION_CONTINENTS_HELP_VP",
		Values = {
			"TXT_KEY_MAP_OPTION_FRAGMENTED_VP",
			"TXT_KEY_MAP_OPTION_BALANCED_VP",
			"TXT_KEY_MAP_OPTION_CLUSTERED_VP",
			"TXT_KEY_MAP_OPTION_CONTIGUOUS_VP",
			"TXT_KEY_MAP_OPTION_RANDOM",
		},
		DefaultValue = 2, --2,
		SortPriority = -89,
	};
	local land = {
		Name = "TXT_KEY_MAP_OPTION_LAND_VP",
		Description = "TXT_KEY_MAP_OPTION_LAND_HELP_VP",
		Values = {
			"TXT_KEY_MAP_OPTION_FEW_VP",
			"TXT_KEY_MAP_OPTION_LESS_VP",
			"TXT_KEY_MAP_OPTION_STANDARD",
			"TXT_KEY_MAP_OPTION_MORE_VP",
			"TXT_KEY_MAP_OPTION_MUCH_MORE_VP",
			"TXT_KEY_MAP_OPTION_RANDOM"
		},
		DefaultValue = 3, --3,
		SortPriority = -88,
	};
	local plates_set = {
		Name = "TXT_KEY_MAP_OPTION_PLATES_VP",
		Description = "TXT_KEY_MAP_OPTION_PLATES_HELP_VP",
		Values = {
			"TXT_KEY_MAP_OPTION_FEW_VP",
			"TXT_KEY_MAP_OPTION_LESS_VP",
			"TXT_KEY_MAP_OPTION_STANDARD",
			"TXT_KEY_MAP_OPTION_MODERATE",
			"TXT_KEY_MAP_OPTION_MORE_VP",
			"TXT_KEY_MAP_OPTION_RANDOM",
		},
		DefaultValue = 3, --3,
		SortPriority = -87,
	};
	local coastalStarts = {
		Name = "TXT_KEY_MAP_OPTION_COASTAL_START_VP",
		Description = "TXT_KEY_MAP_OPTION_COASTAL_START_HELP_VP",
		Values = {
			"TXT_KEY_MAP_NO",
			"TXT_KEY_MAP_YES",
			"TXT_KEY_MAP_OPTION_RANDOM",
		},
		DefaultValue = 1,
		SortPriority = -86,
	};
	local startPlacement = {
		Name = "TXT_KEY_MAP_OPTION_START_PLACEMENT_VP",
		Description = "TXT_KEY_MAP_OPTION_START_PLACEMENT_HELP_VP",
		Values = {
			"TXT_KEY_MAP_OPTION_LARGEST_LANDMASS_VP",
			"TXT_KEY_MAP_OPTION_ANY_CONTINENTS_VP",
			"TXT_KEY_MAP_OPTION_START_ANYWHERE",
			"Furthest from Others",
			"TXT_KEY_MAP_OPTION_RANDOM",
		},
		DefaultValue = 4,
		SortPriority = -85,
	};
	local cityStatePlacement = {
		Name = "City-State Placement",
		Description = "Normal uses the standard Vox Populi city-state placement. Scattered globally maximizes the distance between city-states.",
		Values = {
			"TXT_KEY_MAP_OPTION_NORMAL",
			"Scattered",
		},
		DefaultValue = 2,
		SortPriority = -84,
	};
	local modBonusAmount = {
		Name = "Extra Resources",
		Description = "Number of bonus resources added by the Even More Resources mod (Coconut, Hardwood, Lead, Pineapple, Potato, Rubber, Sulfur, Titanium). Vox Populi resources and all luxuries are not affected.",
		Values = {},
		DefaultValue = MOD_BONUS_DEFAULT,
		SortPriority = -82,
	};
	for i, name in ipairs({"Few", "Reduced", "Full"}) do
		modBonusAmount.Values[i] = name .. " (" .. MOD_BONUS_PERCENT[i] .. "%)";
	end
	local regionalLuxuries = {
		Name = "Regional Luxuries",
		Description = "Where the copies of your regional luxury go, besides those placed at your start. Near: at most " .. REGIONAL_LUXURY_MAX_DISTANCE .. " tiles from your capital by land and coast, farther only if there is no room left. Standard: anywhere in your region, as in Vox Populi. The number of copies is the same.",
		Values = {
			"Near (max " .. REGIONAL_LUXURY_MAX_DISTANCE .. " tiles)",
			"Standard",
		},
		DefaultValue = 1,
		SortPriority = -81,
	};
	return world_age, temperature, rainfall, sea_level, resources, islands, plate_motion, continents, land, plates_set, map_ratio, size_mod, ocean_rifts,arctic_width, coastalStarts, startPlacement, cityStatePlacement, modBonusAmount, regionalLuxuries
end

-- The engine can return nil for an option absent from setup. Keep the
-- existing numeric indices, defaults and random choices in every mode.
local function ReadMapOption(index, defaultValue, maxValue)
	local value = Map.GetCustomOption(index)
	if type(value) ~= "number" or value < 1 or value > maxValue or value ~= math.floor(value) then
		return defaultValue
	end
	return value
end

function FractalWorld:ShiftPlotTypes()
	local stripRadius = self.stripRadius;
	local shift_x = 0;

	shift_x = self:DetermineXShift();
	print("Shift",shift_x);

	self:ShiftPlotTypesBy(shift_x, 0);
end

local mapWidth;
local mapHeight;
local numPlates;
local maps;
local numMaps = 4;
local skewFactor;
local skewFactor2;
local plateMap = {};
local plates = {};
local xOffset = 0;
local balancedRandom = 0;
local rain;

local size_modMultiplier = 1;
local fLatitudeChange = 0;

function GetMapInitData(worldSize)
	-- This function can reset map grid sizes or world wrap settings.
	print("")
	print("------------------ Generating Map --------------------------")
	print("")

	local map_ratio		=	ReadMapOption(11, 3, 6);
	local size_mod 		=	ReadMapOption(12, 5, 10);
	
	if (size_mod == 10) then			-- Random
		size_mod = 1 + Map.Rand(5, "Random Size Modifier Setting") + Map.Rand(3, "Random Size Modifier Setting 2") + Map.Rand(3, "Random Size Modifier Setting 3");
	end
	if (size_mod == 1) then
		size_modMultiplier = 0.80;	-- Compressed size - 80%
	elseif (size_mod == 2) then
		size_modMultiplier = 0.85;	-- Squeezed size - 85%
	elseif (size_mod == 3) then
		size_modMultiplier = 0.90;	-- Reduced size - 90%
	elseif (size_mod == 4) then
		size_modMultiplier = 0.95;	-- Smaller size - 95%
	elseif (size_mod == 5) then
		size_modMultiplier = 1.00;	-- Normal size - 100%
	elseif (size_mod == 6) then
		size_modMultiplier = 1.05;	-- Plus size - 105%
	elseif (size_mod == 7) then
		size_modMultiplier = 1.10;	-- Extra size - 110%
	elseif (size_mod == 8) then
		size_modMultiplier = 1.15;	-- Super size - 115%
	elseif (size_mod == 9) then
		size_modMultiplier = 1.20;	-- Gigantic size - 120%
	end
	print("Map Size Modifier:   (" .. size_mod .. ") " .. size_modMultiplier * 100 .. "%" );
	
		
	local map_ratioMultiplierW = 1;
	local map_ratioMultiplierH = 1;
	if (map_ratio == 6) then			-- Random
		map_ratio = 1 + Map.Rand(3, "Random Map Size Ratio Setting") + Map.Rand(3, "Random Map Size Ratio Setting 2");
	end
	if (map_ratio == 1) then			-- Squared
		map_ratioMultiplierW = 0.9;
		map_ratioMultiplierH = 1.1;
		fLatitudeChange = 0.05;
	elseif (map_ratio == 2) then		-- Squarish
		map_ratioMultiplierW = 0.95;
		map_ratioMultiplierH = 1.05;
		fLatitudeChange = 0.03;
	elseif (map_ratio == 3) then		-- Rectangular
		map_ratioMultiplierW = 1;
		map_ratioMultiplierH = 1;
		fLatitudeChange = 0;
	elseif (map_ratio == 4) then		-- Wide Rectangular
		map_ratioMultiplierW = 1.05;
		map_ratioMultiplierH = 0.95;
		fLatitudeChange = -0.03;
	elseif (map_ratio == 5) then		-- Rectilinear
		map_ratioMultiplierW = 1.1;
		map_ratioMultiplierH = 0.9;
		fLatitudeChange = -0.05;
	end
	print("Map Size Ratio:      (" .. map_ratio .. ") Width: " .. map_ratioMultiplierW * 100 .. "%, Height: " .. map_ratioMultiplierH * 100 .. "%");
		
	local worldsizes = {
			[GameInfo.Worlds.WORLDSIZE_DUEL.ID] = {44, 26},
			[GameInfo.Worlds.WORLDSIZE_TINY.ID] = {60, 40},
			[GameInfo.Worlds.WORLDSIZE_SMALL.ID] = {72, 46},
			[GameInfo.Worlds.WORLDSIZE_STANDARD.ID] = {88, 58},
			[GameInfo.Worlds.WORLDSIZE_LARGE.ID] = {114, 70},
			[GameInfo.Worlds.WORLDSIZE_HUGE.ID] = {140, 88}
	}
	local grid_size = worldsizes[worldSize];
	--
	local world = GameInfo.Worlds[worldSize];
	if(world ~= nil) then
		print("--");
		print("Default map size:    Width: " .. grid_size[1] .. ", Height: " .. grid_size[2]);
		print("Modified map size:   Width: " .. math.floor((grid_size[1] * map_ratioMultiplierW) * math.sqrt(size_modMultiplier)) .. ", Height: " .. math.floor((grid_size[2] * map_ratioMultiplierH) * math.sqrt(size_modMultiplier)));
		print("--");
	return {
		Width = math.floor((grid_size[1] * map_ratioMultiplierW) * math.sqrt(size_modMultiplier)),
		Height = math.floor((grid_size[2] * map_ratioMultiplierH) * math.sqrt(size_modMultiplier)),
		WrapX = true,
	};
    end
end

function InitHeightmaps()
	maps = {}

	for i=0, numMaps, 1 do
		maps[i] = {}

		factor = math.pow(2,i);

		for x = 0, math.ceil(mapWidth/factor), 1 do
			for y = 0, math.ceil(mapWidth/factor), 1 do
				q = (y * (math.ceil(mapWidth/factor)+1)) + x;
				maps[i][q] = RandomFloat() * 2 - 1;
			end
		end
	end
end

function Interpolate(a, b, x)
	ft = x * math.pi;
	f = (1 - math.cos(ft)) * 0.5;

	return  a*(1.0-f) + b*f;
end

function RandomFloat()
	local max = Map.Rand(16384,"Random float");
	return max/16384.0;
end

function GetHeightFromMap(i,x,y)
	factor = math.pow(2,i);

	indexX = x/factor;
	indexY = y/factor;
	intX = math.floor(indexX);
	intY = math.floor(indexY);
	fracX = indexX - intX;
	fracY = indexY - intY;

	q = (intY * (math.ceil(mapWidth/factor)+1)) + intX;
	q2 = ((intY+1) * (math.ceil(mapWidth/factor)+1)) + intX;
	r1 = Interpolate(maps[i][q], maps[i][q+1], fracX);
	r2 = Interpolate(maps[i][q2], maps[i][q2+1], fracX);

	return Interpolate(r1, r2, fracY);
end

function GetHeight(x,y,n,f)
	x = (x + xOffset) % mapWidth
	height = 0;
	for mapIndex, thisMap in ipairs(maps) do
		if mapIndex < numMaps-f then
			height = height + GetHeightFromMap(mapIndex,x,y)/(math.pow(n, numMaps-(mapIndex-1)));
		end
	end

	return height;
end

function FractalWorld:GeneratePlotTypes(args)
	-- A repeated generation in the same Lua context must not retain plates
	-- or the previous map's seam shift.
	plates, plateMap, xOffset = {}, {}, 0

	-- Set variables for custom options, 1-5 are reserved for default civ 5 options
	local islands 		=	ReadMapOption(6, 4, 7);
	local plate_motion	=	ReadMapOption(7, 2, 5);
	local continents	=	ReadMapOption(8, 2, 5);
	local land 			=	ReadMapOption(9, 3, 6);
	local plates_set 	=	ReadMapOption(10, 3, 6);
	local ocean_rifts	=	ReadMapOption(13, 2, 3);
	local arctic_width	=	ReadMapOption(14, 2, 4);

	local getWorldSize	=	Map.GetWorldSize();

	skewFactor = { RandomFloat()*2+1, RandomFloat()+1, RandomFloat()+1,  RandomFloat()*6+5, RandomFloat()*3+3, RandomFloat()*2+2,  RandomFloat()*7, RandomFloat()*7, RandomFloat()*7};
	skewFactor2 = { RandomFloat()*10+5, RandomFloat()*5+5, RandomFloat()*5+3, RandomFloat()*5+3, RandomFloat()*7, RandomFloat()*7, RandomFloat()*7, RandomFloat()*7};

	local WorldSizeTypes = {};
	for row in GameInfo.Worlds() do
		WorldSizeTypes[row.Type] = row.ID;
	end

	local platesSizes = {
		[WorldSizeTypes.WORLDSIZE_DUEL]     = 16, -- 4
		[WorldSizeTypes.WORLDSIZE_TINY]     = 24, -- 8
		[WorldSizeTypes.WORLDSIZE_SMALL]    = 32, -- 16
		[WorldSizeTypes.WORLDSIZE_STANDARD] = 40, -- 20
		[WorldSizeTypes.WORLDSIZE_LARGE]    = 60, -- 24
		[WorldSizeTypes.WORLDSIZE_HUGE]		= 80  -- 32
	}

	numPlates = platesSizes[getWorldSize];

	if (plates_set == 6) then				-- Random
		plates_set = 1 + Map.Rand(3, "Random Plates Setting") + Map.Rand(3, "Random Plates Setting 2");
	end
	if (plates_set == 1) then				-- Few
		numPlates = numPlates * 0.6;
		print("Plates option:       (1) Few      [" .. numPlates .. " Plates]");
	elseif (plates_set == 2) then			-- Less
		numPlates = numPlates * 0.8;
		print("Plates option:       (2) Less     [" .. numPlates .. " Plates]");
	elseif (plates_set == 3) then			-- Standard
		numPlates = numPlates;
		print("Plates option:       (3) Standard [" .. numPlates .. " Plates]");
	elseif (plates_set == 4) then			-- Moderate
		numPlates = numPlates * 1.2;
		print("Plates option:       (4) Moderate [" .. numPlates .. " Plates]");
	elseif (plates_set == 5) then			-- More
		numPlates = numPlates * 1.4;
		print("Plates option:       (5) More     [" .. numPlates .. " Plates]");
	end

	mapWidth = self.iNumPlotsX;
	mapHeight = self.iNumPlotsY;
	
	if (arctic_width == 4) then			-- Random
		arctic_width = 1 + Map.Rand(2, "Random Arctic Ocean Width Setting") + Map.Rand(2, "Random Arctic Ocean Width Setting 2");
	end
	print ("Arctic Ocean width:  (" .. arctic_width .. ")");
	
	-- we generate the first two plates at the poles. we'll fill them with water later, this reduces the amount of arctic land
	-- the remaining plates are generated at random positions
	numPlates = numPlates + 2
	for i = 1, numPlates, 1 do
		plates[i] = {};
		plates[i].x = Map.Rand(mapWidth, "centerX of Plate");
		if (i == 1) then
			plates[i].y = 1
			plates[i].mass = 14 + arctic_width;
		elseif (i == 2) then
			plates[i].y = mapHeight-1
			plates[i].mass = 14 + arctic_width;
		else
			plates[i].y = Map.Rand(mapHeight - 2*math.floor(arctic_width*mapHeight*5/100), "centerY of Plate") + math.floor(arctic_width*mapHeight*5/100)
			plates[i].mass = Map.Rand(3, "mass of Plate") + 10;
		end
		plates[i].size = 0;
		plates[i].terrainType = "?";
		plates[i].neighbours_borders = {};
		plates[i].neighbours_relativeMotions = {};
		plates[i].velocity = {};
		plates[i].velocity.x = Map.Rand(21, "velocity in x direction")-10;
		plates[i].velocity.y = Map.Rand(21, "velocity in y direction")-10;
	end

	neighbours = {};
	for i = 1, numPlates, 1 do
		neighbours[i] = {};
		for j = 1, numPlates, 1 do
			neighbours[i][j] = 0;
		end
	end

	for x = 0, mapWidth-1, 1 do
		for y = 0, mapHeight-1, 1 do
			CachePartOfPlate(x,y);
		end
	end
	
	for x = 0, mapWidth-1, 1 do
		for y = 0, mapHeight-1, 1 do
			currentPlate = PartOfPlate(x,y);
			info = GetPlateBoundaryInfo(x, y);
			for infoIndex, thisPlateInfo in ipairs(info) do
				if (infoIndex ~= currentPlate) then
					neighbours[currentPlate][infoIndex] = neighbours[currentPlate][infoIndex]+thisPlateInfo;
				end
			end
		end
	end
	
	for plateIndex, thisPlate in ipairs(plates) do
		thisPlate.neighbours_borders = neighbours[plateIndex];
	end

	InitHeightmaps()

	for plateIndex, thisPlate in ipairs(plates) do
		motions = {};
		for plateIndex2, thatPlate in ipairs(plates) do
			motions[plateIndex2] = {};
			if (thisPlate.neighbours_borders[plateIndex2] > 0) then
				x = thatPlate.velocity.x - thisPlate.velocity.x;
				y = thatPlate.velocity.y - thisPlate.velocity.y;

				motions[plateIndex2].x = x;
				motions[plateIndex2].y = y;

				mag = math.sqrt(x*x+y*y);
				if (mag < 5) then
					motions[plateIndex2].boundaryType = "Passive";
				else
					xNorm = x/mag;
					yNorm = y/mag;

					dirX = thatPlate.x - thisPlate.x;
					dirY = thatPlate.y - thisPlate.y;

					dirMag = math.sqrt(dirX*dirX+dirY*dirY);
					dirXNorm = dirX/dirMag;
					dirYNorm = dirY/dirMag;

					dotProduct = xNorm*dirXNorm + yNorm*dirYNorm;

					if (dotProduct < -0.5) then
						motions[plateIndex2].boundaryType = "Collision";
					elseif (dotProduct > 0.5) then
						motions[plateIndex2].boundaryType = "Rift";
					else
						motions[plateIndex2].boundaryType = "Transform";
					end
				end
			end
		end
		thisPlate.neighbours_relativeMotions = motions;
	end

	for x = 0, mapWidth-1, 1 do
		for y = 0, mapHeight-1, 1 do
			local currentPlate = PartOfPlate(x, y);
			plates[currentPlate].size = plates[currentPlate].size + 1;
		end
	end
	
	-- Plate positions have been determined and each tile on the map is assigned a plate.
	-- In the following, each plate will be assigned one of five possible types: Continental, Ocean, Deep Ocean, Fractal and Islands.
	-- The generated terrain will depend on the plate type.
	-- We will now calculate the percentage of plots on the map that should be assigned to each of the plate types.

	if (islands == 7) then				-- Random
		islands = 1 + Map.Rand(3, "Random Islands Setting") + Map.Rand(4, "Random Islands Setting 2");
	end
	local islandPercentDesired = 0; -- the percentage of plots on the map that should be on island plates
	if (islands == 1) then				-- None
		islandPercentDesired = 0; 
		print("Islands option:      (1) None");
	elseif (islands == 2) then			-- Few
		islandPercentDesired = 0.03;
		print("Islands option:      (2) Few");
	elseif (islands == 3) then			-- Scattered
		islandPercentDesired = 0.07;
		print("Islands option:      (3) Scattered");
	elseif (islands == 4) then			-- Standard
		islandPercentDesired = 0.10;
		print("Islands option:      (4) Standard");
	elseif (islands == 5) then			-- More
		islandPercentDesired = 0.15;
		print("Islands option:      (5) More");
	elseif (islands == 6) then			-- Abundant
		islandPercentDesired = 0.30;
		print("Islands option:      (6) Abundant");
	end
	
	local sea_level = ReadMapOption(4, 3, 6);
	if (sea_level == 6) then			-- Random
		sea_level = 1 + Map.Rand(3, "Random Sea Level") + Map.Rand(3, "Random Sea Level 2");
	end
	local sea_levelModifier = 0;
	if (sea_level == 1) then			-- Shallow
		sea_levelModifier = -0.05;
		print("Sea Level option:    (1) Shallow");
	elseif (sea_level == 2) then		-- Low
		 sea_levelModifier = -0.025;
		print("Sea Level option:    (2) Low");
	elseif (sea_level == 3) then		-- Medium
		sea_levelModifier = 0;
		print("Sea Level option:    (3) Medium");
	elseif (sea_level == 4) then		-- High
		 sea_levelModifier = 0.025;
		print("Sea Level option:    (4) High");
	elseif (sea_level == 5) then		-- Extreme
		 sea_levelModifier = 0.05;
		print("Sea Level option:    (5) Extreme");
	end

	local landSize = 0.25

	if (land == 6) then					-- Random
		land = 1 + Map.Rand(3, "Random Land Setting") + Map.Rand(3, "Random Land Setting 2");
	end
	local landModifier = 0;
	if (land == 1) then
		landModifier = -0.25;
		print("Land option:         (1) Few");
	elseif (land == 2) then
		landModifier = -0.125;
		print("Land option:         (2) Less");
	elseif (land == 3) then
		landModifier = -0.00;
		print("Land option:         (3) Standard");
	elseif (land == 4) then
		landModifier = 0.125;
		print("Land option:         (4) More");
	elseif (land == 5) then
		landModifier = 0.25;
		print("Land option:         (5) Much More");
	end
	
	-- the desired percentage of plots that should be on landmasses (continental or fractal plates)
	local landPercentDesired = landSize * (1 + landModifier)

	-- sea level modifier: convert some land to islands (or vice versa). it is intended that this also affects the total amount of land
	landPercentDesired = landPercentDesired - sea_levelModifier
	islandPercentDesired = islandPercentDesired + sea_levelModifier
	if (islandPercentDesired < 0) then
		islandPercentDesired = 0
	end
	
	local island_land_factor = 0.25 -- assume this percentage of the plots on island plates are land tiles
	local landAmountReduced_island = 0.5
	-- for each land tile on an island, reduce the desired number of landmass tiles by this factor. Otherwise settings with many islands would have too much land
	landPercentDesired = landPercentDesired - islandPercentDesired*island_land_factor*landAmountReduced_island
	

	
	print("--")
	print("Desired Percentage of Plots on Landmasses: " .. string.format("%05.2f%%", 100*landPercentDesired),
				string.format("(%.2f%% Base Value, %.2f%% from Land Mod, %.2f%% from Sea Level, %.2f%% from Islands)",
				100*landSize, 100*landSize*landModifier,
				100*(-sea_levelModifier),
				100*(- islandPercentDesired*island_land_factor*landAmountReduced_island)));
	print("--")

	if (continents == 5) then			-- Random
		continents = 1 + Map.Rand(2, "Random Land Cohesion Setting") + Map.Rand(3, "Random Land Cohesion Setting");
	end
	local continents_modifier = 0; -- how much should land plates be clustered
	local fractal_modifier = 0; -- ratio of continent plates to be converted to fractal
	if (continents == 1) then
		continents_modifier = -1;
		fractal_modifier = 0.6 
		print("Cohesion option:     (1) Fragmented");
	elseif (continents == 2) then
		continents_modifier = -0.2;
		fractal_modifier = 0.4
		print("Cohesion option:     (2) Balanced");
	elseif (continents == 3) then
		continents_modifier = 0.2;
		fractal_modifier = 0.2
		print("Cohesion option:     (3) Clustered");
	elseif (continents == 4) then
		continents_modifier = 1;
		fractal_modifier = 0
		print("Cohesion option:     (4) Contiguous");
	end
	fractal_modifier = fractal_modifier + sea_levelModifier
	if (fractal_modifier < 0) then
		fractal_modifier = 0
	end
	
	if (plate_motion == 5) then			-- Random
		plate_motion = 1 + Map.Rand(2, "Random Plate Motion Setting") + Map.Rand(3, "Random Plate Motion Setting 2");
	end
	local plate_motionModifier = 0;
	local plate_motionMultiplier = 0;
	if (plate_motion == 1) then			-- Slow
		plate_motionModifier = -0.05;
		plate_motionMultiplier = 0.66;
		print("Plate Motion option: (1) Slow");
	elseif (plate_motion == 2) then		-- Average
		plate_motionModifier = 0.1;
		plate_motionMultiplier = 1;
		print("Plate Motion option: (2) Average");
	elseif (plate_motion == 3) then		-- Fast
		plate_motionModifier = 0.2;
		plate_motionMultiplier = 2;
		print("Plate Motion option: (3) Fast");
	elseif (plate_motion == 4) then		-- Ramming Speed!
		plate_motionModifier = 0.3;
		plate_motionMultiplier = 2.5;
		print("Plate Motion option: (4) Ramming Speed");
	else								-- Fallback for Random
		plate_motionModifier = 0.15;
		plate_motionMultiplier = 1.5;
	end
	
	
	-- Get Rainfall setting input by user.
	rain = ReadMapOption(3, 2, 4)
	if rain == 4 then
		rain = 1 + Map.Rand(2, "Random Rainfall - Lua") + Map.Rand(2, "Random Rainfall - Lua 2");
	end
	if (rain == 1) then
		print("Rainfall option:     (1) Arid");
	elseif (rain == 2) then
		print("Rainfall option:     (2) Normal");
	else
		print("Rainfall option:     (3) Wet");
	end
	
	if (ocean_rifts == 3) then			-- Random: 25% chance for only one rift
		ocean_rifts = 1 + Map.Rand(4, "Random Ocean Rift Width Setting");
		if ocean_rifts > 2 then
			ocean_rifts = 2
		end
	end
	
	-- Plates at the northern or southern edge of the map are "deep ocean" to reduce the amount of tundra/snow tiles
	for plateIndex, thisPlate in ipairs(plates) do
		thisPlate.terrainDetail = ""
		if (thisPlate.y > (1 - 0.05*arctic_width)*mapHeight or thisPlate.y < 0.05*arctic_width*mapHeight) then
			thisPlate.terrainType = "Deep Ocean";
			thisPlate.terrainDetail = "North/South"
		end
	end
	
	local xFirstRift = 0;
	local xSecondRift = 0;
	-- if the option "Ocean Rifts" is set, we want to generate two rifts that will be "Deep Ocean", so it's not possible to meet all civs before Renaissance
	if (ocean_rifts == 2) then
		
		-- find the best location for the first rift
		-- find the coordinate that would cause the least amount of additional water if all plates with a tile near that coordinate were filled with water
		local leastwater = 99999;
		riftplates = {};
		for x = 0, mapWidth-1, 1 do
			local newplates = {}
			for y = 0, mapHeight-1, 1 do
				for xnear = x-2, x+2, 1 do
					local thisPlate = PartOfPlate(xnear % mapWidth,y);
					if (plates[thisPlate].terrainType ~= "Deep Ocean") then
						newplates[thisPlate]=true;
					end
				end
			end
			local water = 0
			for plate, _ in pairs(newplates) do
				water = water + plates[plate].size;
			end
			if water < leastwater then
				xFirstRift = x;
				leastwater = water;
				riftplates = newplates
			end
		end
		
		-- fill the plates at position xFirstRift with water
		for plate, _ in pairs(riftplates) do
			plates[plate].terrainType = "Deep Ocean"
			plates[plate].terrainDetail = "Rift 1"
		end
	
		local deepOceanPercent = 0;
		
		for plateIndex, thisPlate in ipairs(plates) do
			if (thisPlate.terrainType == "Deep Ocean") then
				deepOceanPercent = deepOceanPercent + thisPlate.size/(mapHeight*mapWidth);
			end
		end
		print("--")
		print("First Rift at x =", xFirstRift)
		
		-- if possible, find a second x-coordinate far enough from the first one for the second rift
		local freeAmountForSecondRift = 1 - deepOceanPercent - landPercentDesired - islandPercentDesired
		if (freeAmountForSecondRift > 0) then
			leastwater = 99999;
			riftplates = {};
			for x = 0, mapWidth-1, 1 do
				local distx = ((xFirstRift-x) + mapWidth/2 ) % mapWidth - mapWidth/2 -- distance between xFirstRift and x, taking into account the map wrap
				if (math.abs(distx) > mapWidth/3) then
					local newplates = {}
					for y = 0, mapHeight-1, 1 do
						for xnear = x-2, x+2, 1 do
							local thisPlate = PartOfPlate(xnear % mapWidth,y);
							if (plates[thisPlate].terrainType ~= "Deep Ocean") then
								newplates[thisPlate]=true;
							end
						end
					end
					local water = 0
					local str = "";
					for plate, _ in pairs(newplates) do
						water = water + plates[plate].size;
					end
					if water < leastwater then
						xSecondRift = x;
						leastwater = water;
						riftplates = newplates
					end
				end
			end
			
			local newOceanSize = 0;
			for plate = 1, #plates do
				if riftplates[plate] then
					newOceanSize = newOceanSize + plates[plate].size/(mapHeight*mapWidth)
				end
			end
			if (newOceanSize > freeAmountForSecondRift and newOceanSize <= freeAmountForSecondRift + islandPercentDesired) then
				-- if necessary, reduce islandPercentDesired to make room for the rift
				islandPercentDesired = islandPercentDesired - (newOceanSize - freeAmountForSecondRift)
				print(string.format(" Reducing islands by %02.2f%% to make room for second rift. New desired percentage of islands:%02.2f%%",
					100*(newOceanSize - freeAmountForSecondRift), 100*islandPercentDesired))
				freeAmountForSecondRift = 1 - deepOceanPercent - landPercentDesired - islandPercentDesired
			end
			
			if (newOceanSize <= freeAmountForSecondRift) then
			
				print("Second Rift at x =", xSecondRift)
				for plate, _ in pairs(riftplates) do
					plates[plate].terrainType = "Deep Ocean"
					plates[plate].terrainDetail = "Rift 2"
				end
			else
				ocean_rifts = 1
				print("Not enough space for second Rift. Current Ocean:", string.format("%02.2f", 100*deepOceanPercent),
					"Free space left:",string.format("%02.2f",100*freeAmountForSecondRift),
					"Second Rift would consume", string.format("%02.2f", 100*newOceanSize))
			end
		else
			ocean_rifts = 1
			print("Not enough space for second Rift. Ocean:", deepOceanPercent,"Free space left:",string.format("%02.2f",freeAmountForSecondRift))
		end
		
		-- move the map wrap to the coordinate of the first rift, having water at the map wrap makes the minimap look nicer. note that this affects the values returned by `PartOfPlate` and other function
		xOffset = xFirstRift
	end
	
	print("--")
		
	deepOceanPercent = 0;
	for plateIndex, thisPlate in ipairs(plates) do
		if (thisPlate.terrainType == "Deep Ocean") then
			deepOceanPercent = deepOceanPercent + thisPlate.size/(mapHeight*mapWidth);
		end
	end
	
	-- if possible and desired, convert some of the land amount to fractal
		
	-- ratio of land we expect on Fractal plates
	local fractal_land_factor = 0.50; 

	if (fractal_modifier > 0) then
		-- we need to reserve more space for fractal plates than for continental plates to get the same amount land tiles
		local freeSpace = 1 - deepOceanPercent - islandPercentDesired 		-- tiles that can be used for continental/fractal

		-- we want to have a total of landPercentDesired land tiles (continental or fractal).
		-- On continental plates we expect a land ratio of 1, on fractal plates a ratio of fractal_land_factor

		-- In the previous calculations we made sure that freeSpace > landPercentDesired, so there's always enough space if we use only continental plates
		-- We would like to convert a share of fractal_modifier continent plates to fractal, let's see if this works
		if (landPercentDesired * (1 - fractal_modifier) + (landPercentDesired * fractal_modifier / fractal_land_factor) > freeSpace) then
			-- we don't have enough space! reduce fractal_modifier accordingly
			fractal_modifier = (freeSpace - landPercentDesired) / (landPercentDesired/fractal_land_factor - landPercentDesired)
			print("fractal_modifier reduced because we don't have enough empty space. New value: ", fractal_modifier)
		end
	end
	
	-- these are the percentages of tiles that we want to fill with Fractal Plates and Continental Plates
	local fractalPercentDesired = landPercentDesired * fractal_modifier / fractal_land_factor
	local continentalPercentDesired = landPercentDesired * (1 - fractal_modifier)
	-- islandPercentDesired has already been calculated
	-- the remaining space is filled with Ocean
	local randomOceanPercentDesired = (1 - deepOceanPercent - continentalPercentDesired - fractalPercentDesired - islandPercentDesired)

	-- we now go through the available plates and assign to each plate a type
	-- when doing so, we make sure that the values continentalPercentDesired etc. are not exceeded
	-- also, we do the calculation separately for the plates west of rift1 and for the plates east of rift1, so the distribution of plate types is similar on both sides
	
	-- rift calculations, if applicable
	local numUnassignedPlotsBetweenRifts = 0
	local numUnassignedPlotsTotal = 0
	local riftWest = -1
	local riftEast = -1
	if (ocean_rifts == 2) then
		riftWest = math.min(xFirstRift, xSecondRift)
		riftEast = math.max(xFirstRift, xSecondRift)
		for plateIndex, thisPlate in ipairs(plates) do
			if (thisPlate.terrainType == "?") then
				if (riftWest <= thisPlate.x and thisPlate.x < riftEast) then
					numUnassignedPlotsBetweenRifts = numUnassignedPlotsBetweenRifts + thisPlate.size
				end	
				numUnassignedPlotsTotal = numUnassignedPlotsTotal + thisPlate.size
			end
		end
	end
	
	-- keep track of the current values
	local continentalPercent = 0
	local fractalPercent = 0
	local islandPercent = 0
	local randomOceanPercent = 0
	
	for rift = 1, ocean_rifts, 1 do
		print("Plate Region", rift)
		
		local desired_percent = 1  -- (num tiles in this region) / (total num tiles to be filled)
		if (ocean_rifts == 2 and rift == 1) then
			desired_percent = numUnassignedPlotsBetweenRifts / numUnassignedPlotsTotal
		end
		
		-- first assign all continental plates, then the fractal plates, then island, then ocean
		plateTypeToFill = "Continental"
		
		repeat
			-- what is the highest possible size the next plate can have?
			local deficit
			if (plateTypeToFill == "Continental") then
				deficit = continentalPercentDesired * desired_percent - continentalPercent;
			elseif (plateTypeToFill == "Fractal") then
				deficit = fractalPercentDesired * desired_percent - fractalPercent;
			elseif (plateTypeToFill == "Islands") then
				deficit = islandPercentDesired * desired_percent - islandPercent;
			else
				deficit = randomOceanPercentDesired * desired_percent - randomOceanPercent;
			end
			
			-- find best next plate to fill
			-- we calculate a score based on the size of the plate and the number of adjacent land tiles
			-- the idea is to fill large plates first, and to prefer having land plates that are adjacent to each other
			
			local bestPlate = 0
			local bestScore = -99999
			local plateToFillFound = false
			for plateIndex, thisPlate in ipairs(plates) do
				-- if rift==1 and ocean_rift==2, only consider the plates between the rifts. in all other cases, consider all (remaining) plates
				if (thisPlate.terrainType == "?" and ((ocean_rifts == rift) or (riftWest <= thisPlate.x and thisPlate.x < riftEast))) then
					plateToFillFound = true
					-- if we're filling ocean plates, we know that every remaining plate has to be "ocean", there are no other types left
					-- so we can simplify
					if (plateTypeToFill == "Ocean") then
						bestPlate = plateIndex
						break
					end
					-- for all other plate types, make sure we don't exceed the limit
					if (thisPlate.size/(mapHeight*mapWidth) < deficit) then
						score = thisPlate.size
						for plateIndex2, neighborPlate in ipairs(plates) do
							if (neighborPlate.terrainType == "Continental") then
								score = score + continents_modifier * thisPlate.neighbours_borders[plateIndex2]
							elseif (neighborPlate.terrainType == "Fractal") then
								score = score + continents_modifier * thisPlate.neighbours_borders[plateIndex2] * fractal_land_factor
							end
						end
						if (score > bestScore) then
							bestScore = score
							bestPlate = plateIndex
						end
					end
				end
			end
			
			
			if (plateToFillFound) then
				
				if (bestPlate == 0) then
					-- we didn't find a plate that would not take us over the DesiredAmount limit of this plate, but there are still plates left to fill
					-- so we have to continue with the next plate type
					local newPlateType
					if (plateTypeToFill == "Continental") then
						newPlateType = "Fractal"
					elseif (plateTypeToFill == "Fractal") then
						newPlateType = "Islands"
					elseif (plateTypeToFill == "Islands") then
						newPlateType = "Ocean"
					end
					plateTypeToFill = newPlateType
					-- in the next iteration of the loop, we will repeat the scoring for the new plate type
				else
					local thisPlate = plates[bestPlate];

					-- assign the desired plate type
					thisPlate.terrainType = plateTypeToFill
					
					-- keep track of the values
					if (plateTypeToFill == "Continental") then
						continentalPercent = continentalPercent + thisPlate.size/(mapHeight*mapWidth);
					elseif (plateTypeToFill == "Fractal") then
						fractalPercent = fractalPercent + thisPlate.size/(mapHeight*mapWidth);
					elseif (plateTypeToFill == "Islands") then
						islandPercent = islandPercent + thisPlate.size/(mapHeight*mapWidth);
					else
						randomOceanPercent = randomOceanPercent + thisPlate.size/(mapHeight*mapWidth);
					end
					
					print("Plate No.", bestPlate, "x", thisPlate.x, "y", thisPlate.y, "Size", string.format("%02.2f", thisPlate.size/(mapHeight*mapWidth)*100), "Type", thisPlate.terrainType)
				end
			end
		until (not plateToFillFound)
	end
		
	print("--");
	print("Amount of deep ocean:         ", string.format("%05.2f",   deepOceanPercent*100).."%", "(Desired: " .. string.format("%05.2f",          deepOceanPercent*100).."%)");
	print("Amount of continental:        ", string.format("%05.2f", continentalPercent*100).."%", "(Desired: " .. string.format("%05.2f", continentalPercentDesired*100).."%)");
	print("Amount of fractal:            ", string.format("%05.2f",     fractalPercent*100).."%", "(Desired: " .. string.format("%05.2f",     fractalPercentDesired*100).."%)");
	print("Amount of islands:            ", string.format("%05.2f",      islandPercent*100).."%", "(Desired: " .. string.format("%05.2f",      islandPercentDesired*100).."%)");
	print("Amount of random ocean:       ", string.format("%05.2f", randomOceanPercent*100).."%", "(Desired: " .. string.format("%05.2f", randomOceanPercentDesired*100).."%)");
	print("--");
	print("--");
	
	-- if no rifts were calculated: find the x-coordinate at which there is the most amount of water, it will be our new map wrap
	if (ocean_rifts == 1) then
		local mostwater = 0;
		for x = 0, mapWidth-1, 1 do
			local water = 0
			for y = 0, mapHeight-1, 1 do
				for xnear = x-2, x+2, 1 do
					local thisPlate = PartOfPlate(x,y);
					if (plates[thisPlate].terrainType == "Ocean" or plates[thisPlate].terrainType == "Deep Ocean") then
						water = water + 1
					elseif (plates[thisPlate].terrainType == "Fractal") then
						water = water + 1 - fractal_land_factor
					elseif (plates[thisPlate].terrainType == "Islands") then
						water = water + 1 - island_land_factor
					end
				end
			end
			if water > mostwater then
				xOffset = x;
				mostwater = water;
			end
		end
		print("--")
		print("New Map Wrap at x =", xOffset)
	end

	print("Generating Terrain");
	
	for x = 0, mapWidth-1, 1 do
		for y = 0, mapHeight-1, 1 do
			local i = y * self.iNumPlotsX + x;
			local currentPlate = PartOfPlate(x, y);

			neighbour = AdjacentToPlate(x,y);
			--neighbour2 = -1;
			--if (neighbour <= 0) then neighbour2 = OneOff(x,y,plates) end
			--[[if (neighbour > 0) then
				boundaryType = plates[currentPlate].neighbours_relativeMotions[neighbour].boundaryType;
				if (boundaryType == "Collision") then
					self.plotTypes[i] = PlotTypes.PLOT_MOUNTAIN;
				elseif (boundaryType == "Transform") then
					self.plotTypes[i] = PlotTypes.PLOT_HILLS;
				elseif (boundaryType == "Rift") then
					self.plotTypes[i] = PlotTypes.PLOT_OCEAN;
				else
					self.plotTypes[i] = PlotTypes.PLOT_LAND;
				end
			else
				self.plotTypes[i] = PlotTypes.PLOT_LAND;
			end]]--

			local value;
			if (plates[currentPlate].terrainType == "Deep Ocean" or plates[currentPlate].terrainType == "Ocean") then value = -1;
			elseif (plates[currentPlate].terrainType == "Continental") then
				value = GetHeight(x,y,2.2,0)+0.2;
				if (value < 0 and NumAdjacentLandTiles(x,y,2.2,0,0,0.2) >= 4) then value = 0.11 end
			elseif (plates[currentPlate].terrainType == "Islands") then
				value = GetHeight(x,y,2,2)-0.05;
				if (value < 0 and NumAdjacentLandTiles(x,y,2.0,2,0,-0.05) >= 2) then value = 0.1 end
			elseif (plates[currentPlate].terrainType == "Fractal") then
				value = GetHeight(x,y,1.5,1)-0.05;
				if (value < 0 and NumAdjacentLandTiles(x,y,1.5,1,0,-0.05) >= 3) then value = 0.1 end
			end

			if (neighbour > 0 and value > -1) then
				boundaryType = plates[currentPlate].neighbours_relativeMotions[neighbour].boundaryType;
				if (boundaryType == "Collision") then
					terrainType = plates[currentPlate].terrainType;
					terrainTypeN = plates[neighbour].terrainType;

					if (terrainType == "Continental") then
						value = value + 0.05 + RandomFloat()/5.0 + plate_motionModifier;
					elseif (terrainType == "Fractal") then
						if (terrainTypeN == "Ocean" or terrainTypeN == "Islands") then
							value = value + RandomFloat()/5.0 + plate_motionModifier;
						else
							value = value + 0.05 + RandomFloat()/5.0 + plate_motionModifier;
						end
					elseif (terrainType == "Islands") then
						value = value + 0.15 + RandomFloat()/2.5 + plate_motionModifier;
					else
						if (terrainTypeN == "Continental") then
							value =  RandomFloat()/2.5 - 0.05;
						else
							value = value + 0.1 + RandomFloat()/2.5;
						end
					end

					if (value < 0.1 + RandomFloat()/5.0 and RandomFloat() < 0.5) then
						value = value - 0.5;
					end
				elseif (boundaryType == "Transform") then
					value = value - (0.05 - RandomFloat()/10.0) * plate_motionMultiplier;
				elseif (boundaryType == "Rift") then
					value = value - 0.05 - RandomFloat()/20.0 - plate_motionModifier/2;
					if (RandomFloat() > 0.97) then value = 0.5 end
				end
			end


			local hillRandom = RandomFloat()/2.0
			if (value < 0) then
				self.plotTypes[i] = PlotTypes.PLOT_OCEAN;
			elseif (value < 0.1 + hillRandom) then
				self.plotTypes[i] = PlotTypes.PLOT_LAND;
			elseif (value < 0.4 + hillRandom) then
				self.plotTypes[i] = PlotTypes.PLOT_HILLS;
			else
				self.plotTypes[i] = PlotTypes.PLOT_MOUNTAIN;
			end

			--[[ TEST
			terrainType = plates[currentPlate].terrainType;
			if (terrainType == "Deep Ocean" or terrainType == "Ocean") then
				self.plotTypes[i] = PlotTypes.PLOT_OCEAN;
			elseif (terrainType == "Islands") then
				self.plotTypes[i] = PlotTypes.PLOT_LAND;
			elseif (terrainType == "Fractal") then
				self.plotTypes[i] = PlotTypes.PLOT_MOUNTAIN;
			else
				self.plotTypes[i] = PlotTypes.PLOT_HILLS;
			end
			--]]--
		end
	end--]]--
	--[[
	for x = 0, mapWidth-1, 1 do
		for y = 0, mapHeight-1, 1 do
			local i = y * self.iNumPlotsX + x;
			if AdjacentToPlate(x,y) > 0 then
				self.plotTypes[i] = PlotTypes.PLOT_MOUNTAIN;
			--elseif OneOff(x,y,plates) > 0 then
			--	self.plotTypes[i] = PlotTypes.PLOT_HILLS;
			else
				self.plotTypes[i] = PlotTypes.PLOT_OCEAN;
			end
		end
	end--]]--
	--self:ShiftPlotTypes();		
			
	local cntoc = {};
	local cntln = {};
	local cntfl = {};
	local cnthi = {};
	local cntmn = {};
	for i=1,5 do
		cntoc[i] = 0;
		cntln[i] = 0;
		cntfl[i] = 0;
		cnthi[i] = 0;
		cntmn[i] = 0;
	end
	for x = 0, mapWidth-1, 1 do
		for y = 0, mapHeight-1, 1 do
			local pl = plates[PartOfPlate(x,y)]
			local terrain;
			if (pl.terrainType == "Deep Ocean") then
				terrain = 1
			elseif (pl.terrainType == "Ocean") then
				terrain = 2
			elseif (pl.terrainType == "Islands") then
				terrain = 3
			elseif (pl.terrainType == "Fractal") then
				terrain = 4
			else
				terrain = 5
			end
		
			local i = y * self.iNumPlotsX + x;
			if(self.plotTypes[i] == PlotTypes.PLOT_MOUNTAIN) then
				cntmn[terrain] = cntmn[terrain] + 1;
				cntln[terrain] = cntln[terrain] + 1;
			elseif(self.plotTypes[i] == PlotTypes.PLOT_LAND) then
				cntfl[terrain] = cntfl[terrain] + 1;
				cntln[terrain] = cntln[terrain] + 1;
			elseif(self.plotTypes[i] == PlotTypes.PLOT_HILLS) then
				cnthi[terrain] = cnthi[terrain] + 1;
				cntln[terrain] = cntln[terrain] + 1;
			elseif(self.plotTypes[i] == PlotTypes.PLOT_OCEAN) then
				cntoc[terrain] = cntoc[terrain] + 1;
			end
		end
	end
	
	print("--")
	print("--")
	
	local pct = 100/(mapWidth*mapHeight);
	print("Ocean:        ", (cntoc[1]+cntoc[2]+cntoc[3]+cntoc[4]+cntoc[5]) .. "  ",
		string.format("%05.2f%% (DO: %05.2f%%, RO: %05.2f%%, ISL: %05.2f%%, FRT: %05.2f%%, CNT: %05.2f%%)",
		(cntoc[1]+cntoc[2]+cntoc[3]+cntoc[4]+cntoc[5])*pct, cntoc[1]*pct, cntoc[2]*pct, cntoc[3]*pct, cntoc[4]*pct, cntoc[5]*pct));
		
	print("Total Land:   ", (cntln[1]+cntln[2]+cntln[3]+cntln[4]+cntln[5]) .. "  ",
		string.format("%05.2f%% (DO: %05.2f%%, RO: %05.2f%%, ISL: %05.2f%%, FRT: %05.2f%%, CNT: %05.2f%%)",
		(cntln[1]+cntln[2]+cntln[3]+cntln[4]+cntln[5])*pct, cntln[1]*pct, cntln[2]*pct, cntln[3]*pct, cntln[4]*pct, cntln[5]*pct));
		
	print("Flat Land:    ", (cntfl[1]+cntfl[2]+cntfl[3]+cntfl[4]+cntfl[5]) .. "  ",
		string.format("%05.2f%% (DO: %05.2f%%, RO: %05.2f%%, ISL: %05.2f%%, FRT: %05.2f%%, CNT: %05.2f%%)",
		(cntfl[1]+cntfl[2]+cntfl[3]+cntfl[4]+cntfl[5])*pct, cntfl[1]*pct, cntfl[2]*pct, cntfl[3]*pct, cntfl[4]*pct, cntfl[5]*pct));
		
	print("Hills:        ", (cnthi[1]+cnthi[2]+cnthi[3]+cnthi[4]+cnthi[5]) .. "  ",
		string.format("%05.2f%% (DO: %05.2f%%, RO: %05.2f%%, ISL: %05.2f%%, FRT: %05.2f%%, CNT: %05.2f%%)",
		(cnthi[1]+cnthi[2]+cnthi[3]+cnthi[4]+cnthi[5])*pct, cnthi[1]*pct, cnthi[2]*pct, cnthi[3]*pct, cnthi[4]*pct, cnthi[5]*pct));
		
	print("Mountain:     ", (cntmn[1]+cntmn[2]+cntmn[3]+cntmn[4]+cntmn[5]) .. "  ",
		string.format("%05.2f%% (DO: %05.2f%%, RO: %05.2f%%, ISL: %05.2f%%, FRT: %05.2f%%, CNT: %05.2f%%)",
		(cntmn[1]+cntmn[2]+cntmn[3]+cntmn[4]+cntmn[5])*pct, cntmn[1]*pct, cntmn[2]*pct, cntmn[3]*pct, cntmn[4]*pct, cntmn[5]*pct));

	print("--")
	print(string.format("Deep Ocean plates:  %05.2f%% Land. Contributing to total Land Plots: ", 100*cntln[1]/(cntoc[1]+cntln[1])), cntln[1]) 
	print(string.format("Ocean plates:       %05.2f%% Land. Contributing to total Land Plots: ", 100*cntln[2]/(cntoc[2]+cntln[2])), cntln[2]) 
	print(string.format("Island plates:      %05.2f%% Land. Contributing to total Land Plots: ", 100*cntln[3]/(cntoc[3]+cntln[3])), cntln[3]) 
	print(string.format("Fractal plates:     %05.2f%% Land. Contributing to total Land Plots: ", 100*cntln[4]/(cntoc[4]+cntln[4])), cntln[4]) 
	print(string.format("Continental plates: %05.2f%% Land. Contributing to total Land Plots: ", 100*cntln[5]/(cntoc[5]+cntln[5])), cntln[5]) 
	print("--")
	
	-- For debugging: plate types
	local str = ""

	str =  str .. "type1 = cbind("
	for x = 0, mapWidth-1, 1 do
	
		str = str .. "c("
		for y = mapHeight-1, 0, -1 do
			local pl = plates[PartOfPlate(x,y)]
			if (pl.terrainType == "Deep Ocean") then
				str = str .. 1 .. ","
			elseif (pl.terrainType == "Ocean") then
				str = str .. 2 .. ","
			elseif (pl.terrainType == "Islands") then
				str = str .. 3 .. ","
			elseif (pl.terrainType == "Fractal") then
				str = str .. 4 .. ","
			else
				str = str .. 5 .. ","
			end
		end
		str = string.sub(str, 1, -2) .. "),\n"
	end
	str = string.sub(str, 1, -3) .. "); plot_map(type1, title='Plate Types')"

	print(str)
	
	return self.plotTypes;
end

function PartOfPlate(x, y)
	x = (x + xOffset) % mapWidth
	if x < 0 or y < 0 or x >= mapWidth or y >= mapHeight then
		return -1
	end
	
	return plateMap[(x-1)*mapHeight + y - 1]
end


function AddLakes()
	print("Map Generation - Adding Custom Lakes. Based on 'Random Scandinavia'");
	local iW, iH = Map.GetGridSize();
	local iNorth = math.floor(iH * 0.8);
	local iSouth = math.floor(iH * 0.2 + 0.99);
	
	-- Identify candidate plots.
	local lake_plot_candidate_list = {};
	for x = 0, iW - 1 do
		for y = iSouth, iNorth do
			local plot = Map.GetPlot(x, y);
			if not plot:IsWater() then
				if not plot:IsMountain() then
					if not plot:IsRiver() then
						if not plot:IsCoastalLand() then
							table.insert(lake_plot_candidate_list, {x, y});
						end
					end
				end
			end
		end
	end
	local max_possible_lakes = table.maxn(lake_plot_candidate_list);
	print(tostring(max_possible_lakes).." plots eligible for lakes.");
	if max_possible_lakes < 3 then
		return
	end
	
	-- Determine Number of Lakes to be added.
	local worldsizes = { -- Data is {Addition, Maprand} where the addition is added to a random number to reach a total.
		[GameInfo.Worlds.WORLDSIZE_DUEL.ID] = {3, 2},
		[GameInfo.Worlds.WORLDSIZE_TINY.ID] = {5, 3},
		[GameInfo.Worlds.WORLDSIZE_SMALL.ID] = {7, 4},
		[GameInfo.Worlds.WORLDSIZE_STANDARD.ID] = {10, 5},
		[GameInfo.Worlds.WORLDSIZE_LARGE.ID] = {16, 8},
		[GameInfo.Worlds.WORLDSIZE_HUGE.ID] = {22, 11}
		}
	local temp_table = worldsizes[Map.GetWorldSize()];
	local addition = temp_table[1];
	local lake_rand = math.floor(Map.Rand(temp_table[2], "Lua WB Script - Lakes Random"));
	local iNumLakes = addition + lake_rand
	local numLakesAdded = 0;
	local firstRingYIsEven = {{0, 1}, {1, 0}, {0, -1}, {-1, -1}, {-1, 0}, {-1, 1}};
	local firstRingYIsOdd = {{1, 1}, {1, 0}, {1, -1}, {0, -1}, {-1, 0}, {0, 1}};
	
	iNumLakes = math.min(math.floor(iNumLakes * (1 + (rain-2)/3) ), max_possible_lakes) -- Make sure not to target more Lakes than are possible.
	print("Number of Lakes to add =", iNumLakes);
	
	--
	function ApplyHexAdjustment(x, y, plot_adjustments)
		local iW, iH = Map.GetGridSize();
		local adjusted_x, adjusted_y;
		if Map.IsWrapX() then
			adjusted_x = (x + plot_adjustments[1]) % iW;
		else
			adjusted_x = x + plot_adjustments[1];
		end
		if Map.IsWrapY() then
			adjusted_y = (y + plot_adjustments[2]) % iH;
		else
			adjusted_y = y + plot_adjustments[2];
		end
		return adjusted_x, adjusted_y;
	end
	--
	
	-- Create lake size table for the current map.
	local worldsizes = { -- Data is number of table entries for each lake size; size values (# of plots to the lake) range from 1 - 5.
		[GameInfo.Worlds.WORLDSIZE_DUEL.ID] = {11, 7, 2, 0, 0},
		[GameInfo.Worlds.WORLDSIZE_TINY.ID] = {11, 8, 3, 1, 0},
		[GameInfo.Worlds.WORLDSIZE_SMALL.ID] = {11, 8, 3, 1, 0},
		[GameInfo.Worlds.WORLDSIZE_STANDARD.ID] = {11, 9, 4, 2, 1},
		[GameInfo.Worlds.WORLDSIZE_LARGE.ID] = {11, 9, 4, 2, 1},
		[GameInfo.Worlds.WORLDSIZE_HUGE.ID] = {11, 9, 4, 2, 1},
		}
	local plot_targets = worldsizes[Map.GetWorldSize()];
	local lake_size_table = {};
	for current_size = 1, 5 do
		local target = plot_targets[current_size];
		if target > 0 then
			for loop = 1, target do
				table.insert(lake_size_table, current_size);
			end
		end
	end
	local rand_target = table.maxn(lake_size_table);
	
	-- Build Lakes.
	local numDirections = DirectionTypes.NUM_DIRECTION_TYPES;
	for loop = 1, iNumLakes do
		local plotValid = true
		local lake_center_plot
		local center_plot
		
		local numRetries = 0
		repeat
			if (numRetries > 0) then
				print("Retry No. " .. numRetries)
			end
			local rand = 1 + Map.Rand(max_possible_lakes, "Lua WB Script - Choose Lake Center Plot");
			lake_center_plot = lake_plot_candidate_list[rand];
			center_plot = Map.GetPlot(lake_center_plot[1], lake_center_plot[2]);
			plotValid = true
			if center_plot:IsWater() then
				plotValid = false
			else
				for direction = 0, numDirections - 1, 1 do
					local adjacentPlot = Map.PlotDirection(center_plot:GetX(), center_plot:GetY(), direction);
					if (adjacentPlot ~= nil) then
						if (adjacentPlot:IsWater()) then
							plotValid = false
						end
					end
				end
			end
			numRetries = numRetries + 1
		until plotValid == true or numRetries >= 5
		if plotValid == true then
			-- Choose lake target size.
			local lake_size_rand = 1 + Map.Rand(rand_target, "Lua WB Script - Choose Lake Size");
			local lake_size = lake_size_table[lake_size_rand];
			-- If Lake target size is greater than 1 plot, proceed to identify wing plots.
			if lake_size > 1 then
				-- Identify candidate wing plots.
				local x, y = lake_center_plot[1], lake_center_plot[2];
				local wing_plot_candidate_list = {};
				local randomized_first_ring_adjustments = nil;
				local isEvenY = true;
				if y / 2 > math.floor(y / 2) then
					isEvenY = false;
				end
				if isEvenY then
					randomized_first_ring_adjustments = GetShuffledCopyOfTable(firstRingYIsEven);
				else
					randomized_first_ring_adjustments = GetShuffledCopyOfTable(firstRingYIsOdd);
				end
				for attempt = 1, 6 do
					local plot_adjustments = randomized_first_ring_adjustments[attempt];
					local searchX, searchY = ApplyHexAdjustment(x, y, plot_adjustments)
					local plot = Map.GetPlot(searchX, searchY);
					if plot and not plot:IsWater() then
						if not plot:IsMountain() then
							if not plot:IsRiver() then
								local wingplotValid = true;
								for direction = 0, numDirections - 1, 1 do
									local adjacentPlot = Map.PlotDirection(plot:GetX(), plot:GetY(), direction);
									if (adjacentPlot ~= nil) then
										if (adjacentPlot:IsWater()) then
											wingplotValid = false
										end
									end
								end
								if wingplotValid == true then
									table.insert(wing_plot_candidate_list, {searchX, searchY});
								end
							end
						end
					end
				end
				local iNumWingCandidates = table.maxn(wing_plot_candidate_list);
				if iNumWingCandidates >= 1 then
					local iNumWings = math.min(lake_size - 1, iNumWingCandidates)
					-- Create Lake "wing" plots.
					for wing_loop = 1, iNumWings do
						local plot = Map.GetPlot(wing_plot_candidate_list[wing_loop][1], wing_plot_candidate_list[wing_loop][2])
						plot:SetPlotType(PlotTypes.PLOT_OCEAN, false, false);
						plot:SetTerrainType(TerrainTypes.TERRAIN_COAST, false, false);
					end
				end
			end
			-- Create Lake "center" plot.
			center_plot:SetPlotType(PlotTypes.PLOT_OCEAN, false, false);
			center_plot:SetTerrainType(TerrainTypes.TERRAIN_COAST, false, false);
			numLakesAdded = numLakesAdded + 1;
			print("Added lake #" .. loop .. " of size ", tostring(lake_size).." at plot ", lake_center_plot[1], lake_center_plot[2]);
		end
	end

	print(tostring(numLakesAdded).." lakes added.")

	Map.RecalculateAreas();
end

function FeatureGenerator:AddAtolls()
		local iNumAtollsPlaced = 0;
	local direction_types = {
		DirectionTypes.DIRECTION_NORTHEAST,
		DirectionTypes.DIRECTION_EAST,
		DirectionTypes.DIRECTION_SOUTHEAST,
		DirectionTypes.DIRECTION_SOUTHWEST,
		DirectionTypes.DIRECTION_WEST,
		DirectionTypes.DIRECTION_NORTHWEST
	};
	local worldsizes = {
		[GameInfo.Worlds.WORLDSIZE_DUEL.ID] = 4,
		[GameInfo.Worlds.WORLDSIZE_TINY.ID] = 8,
		[GameInfo.Worlds.WORLDSIZE_SMALL.ID] = 10,
		[GameInfo.Worlds.WORLDSIZE_STANDARD.ID] = 14,
		[GameInfo.Worlds.WORLDSIZE_LARGE.ID] = 20,
		[GameInfo.Worlds.WORLDSIZE_HUGE.ID] = 30,
	};
	local atoll_target = worldsizes[Map.GetWorldSize()];
	local atoll_number = atoll_target + Map.Rand(atoll_target, "Number of Atolls to place - LUA");
	
	local feature_atoll;
	for thisFeature in GameInfo.Features() do
		if thisFeature.Type == "FEATURE_ATOLL" then
			feature_atoll = thisFeature.ID;
		end
	end

	local iW, iH = Map.GetGridSize()
	
	local temp_one_tile_island_list, temp_alpha_list, temp_beta_list = {}, {}, {};
	local temp_gamma_list, temp_delta_list, temp_epsilon_list = {}, {}, {};
	for y = 0, iH - 1 do
		for x = 0, iW - 1 do
			local i = y * iW + x + 1; -- Lua tables/lists/arrays start at 1, not 0 like C++ or Python
			local plot = Map.GetPlot(x, y)
			local plotType = plot:GetPlotType()
			if plotType == PlotTypes.PLOT_OCEAN then
				local latitude = math.abs((y - iH/2)/iH * 180)
				if latitude < 25 then
					local featureType = plot:GetFeatureType()
					if featureType ~= FeatureTypes.FEATURE_ICE then
						if not plot:IsLake() then
							local terrainType = plot:GetTerrainType()
							if terrainType == TerrainTypes.TERRAIN_COAST then
								if plot:IsAdjacentToLand() then
									-- Check all adjacent plots and identify adjacent landmasses.
									local iNumLandAdjacent, biggest_adj_area = 0, 0;
									for loop, direction in ipairs(direction_types) do
										local adjPlot = Map.PlotDirection(x, y, direction)
										if adjPlot ~= nil then
											local adjPlotType = adjPlot:GetPlotType()
											if adjPlotType ~= PlotTypes.PLOT_OCEAN then -- Found land.
												iNumLandAdjacent = iNumLandAdjacent + 1;
												if adjPlotType == PlotTypes.PLOT_LAND or adjPlotType == PlotTypes.PLOT_HILLS then
													local iArea = adjPlot:GetArea()
													local adjArea = Map.GetArea(iArea)
													local iNumAreaPlots = adjArea:GetNumTiles()
													if iNumAreaPlots > biggest_adj_area then
														biggest_adj_area = iNumAreaPlots;
													end
												end
											end
										end
									end
									-- Only plots with a single land plot adjacent can be eligible.
									if iNumLandAdjacent == 1 then
										if biggest_adj_area >= 76 then
											-- discard this site
										elseif biggest_adj_area >= 41 then
											table.insert(temp_epsilon_list, i);
										elseif biggest_adj_area >= 17 then
											table.insert(temp_delta_list, i);
										elseif biggest_adj_area >= 8 then
											table.insert(temp_gamma_list, i);
										elseif biggest_adj_area >= 3 then
											table.insert(temp_beta_list, i);
										elseif biggest_adj_area >= 1 then
											table.insert(temp_alpha_list, i);
										--else -- Unexpected result
											--print("** Area Plot Count =", biggest_adj_area);
										end
									end
								end
							end
						end
					end
				end
			end
		end
	end
	local alpha_list = GetShuffledCopyOfTable(temp_alpha_list)
	local beta_list = GetShuffledCopyOfTable(temp_beta_list)
	local gamma_list = GetShuffledCopyOfTable(temp_gamma_list)
	local delta_list = GetShuffledCopyOfTable(temp_delta_list)
	local epsilon_list = GetShuffledCopyOfTable(temp_epsilon_list)

	-- Determine maximum number able to be placed, per candidate category.
	local max_alpha = math.ceil(table.maxn(alpha_list) / 4);
	local max_beta = math.ceil(table.maxn(beta_list) / 5);
	local max_gamma = math.ceil(table.maxn(gamma_list) / 4);
	local max_delta = math.ceil(table.maxn(delta_list) / 3);
	local max_epsilon = math.ceil(table.maxn(epsilon_list) / 4);
	
	-- Place Atolls.
	local plotIndex;
	local i_alpha, i_beta, i_gamma, i_delta, i_epsilon = 1, 1, 1, 1, 1;
	for loop = 1, atoll_number do
		local able_to_proceed = true;
		local diceroll = 1 + Map.Rand(100, "Atoll Placement Type - LUA");
		if diceroll <= 40 and max_alpha > 0 then
			plotIndex = alpha_list[i_alpha];
			i_alpha = i_alpha + 1;
			max_alpha = max_alpha - 1;
			--print("- Alpha site chosen");
		elseif diceroll <= 65 then
			if max_beta > 0 then
				plotIndex = beta_list[i_beta];
				i_beta = i_beta + 1;
				max_beta = max_beta - 1;
				--print("- Beta site chosen");
			elseif max_alpha > 0 then
				plotIndex = alpha_list[i_alpha];
				i_alpha = i_alpha + 1;
				max_alpha = max_alpha - 1;
				--print("- Alpha site chosen");
			else -- Unable to place this Atoll
				--print("-"); print("* Atoll #", loop, "was unable to be placed.");
				able_to_proceed = false;
			end
		elseif diceroll <= 80 then
			if max_gamma > 0 then
				plotIndex = gamma_list[i_gamma];
				i_gamma = i_gamma + 1;
				max_gamma = max_gamma - 1;
				--print("- Gamma site chosen");
			elseif max_beta > 0 then
				plotIndex = beta_list[i_beta];
				i_beta = i_beta + 1;
				max_beta = max_beta - 1;
				--print("- Beta site chosen");
			elseif max_alpha > 0 then
				plotIndex = alpha_list[i_alpha];
				i_alpha = i_alpha + 1;
				max_alpha = max_alpha - 1;
				--print("- Alpha site chosen");
			else -- Unable to place this Atoll
				--print("-"); print("* Atoll #", loop, "was unable to be placed.");
				able_to_proceed = false;
			end
		elseif diceroll <= 90 then
			if max_delta > 0 then
				plotIndex = delta_list[i_delta];
				i_delta = i_delta + 1;
				max_delta = max_delta - 1;
				--print("- Delta site chosen");
			elseif max_gamma > 0 then
				plotIndex = gamma_list[i_gamma];
				i_gamma = i_gamma + 1;
				max_gamma = max_gamma - 1;
				--print("- Gamma site chosen");
			elseif max_beta > 0 then
				plotIndex = beta_list[i_beta];
				i_beta = i_beta + 1;
				max_beta = max_beta - 1;
				--print("- Beta site chosen");
			elseif max_alpha > 0 then
				plotIndex = alpha_list[i_alpha];
				i_alpha = i_alpha + 1;
				max_alpha = max_alpha - 1;
				--print("- Alpha site chosen");
			else -- Unable to place this Atoll
				--print("-"); print("* Atoll #", loop, "was unable to be placed.");
				able_to_proceed = false;
			end
		else
			if max_epsilon > 0 then
				plotIndex = epsilon_list[i_epsilon];
				i_epsilon = i_epsilon + 1;
				max_epsilon = max_epsilon - 1;
				--print("- Epsilon site chosen");
			elseif max_delta > 0 then
				plotIndex = delta_list[i_delta];
				i_delta = i_delta + 1;
				max_delta = max_delta - 1;
				--print("- Delta site chosen");
			elseif max_gamma > 0 then
				plotIndex = gamma_list[i_gamma];
				i_gamma = i_gamma + 1;
				max_gamma = max_gamma - 1;
				--print("- Gamma site chosen");
			elseif max_beta > 0 then
				plotIndex = beta_list[i_beta];
				--print("- Beta site chosen");
				i_beta = i_beta + 1;
				max_beta = max_beta - 1;
			elseif max_alpha > 0 then
				plotIndex = alpha_list[i_alpha];
				i_alpha = i_alpha + 1;
				max_alpha = max_alpha - 1;
				--print("- Alpha site chosen");
			else -- Unable to place this Atoll
				--print("-"); print("* Atoll #", loop, "was unable to be placed.");
				able_to_proceed = false;
			end
		end
		if able_to_proceed and plotIndex ~= nil then
			local x = (plotIndex - 1) % iW;
			local y = (plotIndex - x - 1) / iW;
			local plot = Map.GetPlot(x, y)
			plot:SetFeatureType(feature_atoll, -1);
			iNumAtollsPlaced = iNumAtollsPlaced + 1;
		--else
			--print("** ERROR ** Atoll unable to be placed and/or chosen Plot Index was nil.");
		end
	end
	
end

function CachePartOfPlate(x, y)
	yShift = skewFactor[1]*math.sin(x/skewFactor[4]+skewFactor[7]) + skewFactor[2]*math.sin(x/skewFactor[5]+skewFactor[8]) + skewFactor[3]*math.sin(x/skewFactor[6]+skewFactor[9]);
	xShift = skewFactor[1]*math.sin(y/skewFactor[5]+skewFactor[9]) + skewFactor[2]*math.sin(y/skewFactor[6]+skewFactor[7]) + skewFactor[3]*math.sin(y/skewFactor[4]+skewFactor[8]);

	yFuddle = math.pow((0.5*math.sin(x/skewFactor2[1]+skewFactor2[5])+0.5*math.sin(x/skewFactor2[2]+skewFactor2[6])),2)*(math.sin(x*skewFactor2[3]+skewFactor2[7])+math.sin(x*skewFactor2[4]+skewFactor2[8]));
	xFuddle = math.pow((0.5*math.sin(y/skewFactor2[1]+skewFactor2[6])+0.5*math.sin(y/skewFactor2[2]+skewFactor2[7])),2)*(math.sin(y*skewFactor2[3]+skewFactor2[8])+math.sin(y*skewFactor2[4]+skewFactor2[5]));

	xAdj = x + xShift+xFuddle;
	yAdj = y + yShift+yFuddle;

	local distanceToPlate = {};
	for plateIndex, thisPlate in ipairs(plates) do
		-- convert distances to latitute/longitude, then use formula for distance calculations on spheres
		local lat1 = math.pi * (yAdj - mapHeight/2) / (mapHeight + 1)
		local lat2 = math.pi * (thisPlate.y - mapHeight/2) / (mapHeight + 1)
		local lon1 = 2 * math.pi * xAdj / (mapWidth)
		local lon2 = 2 * math.pi * thisPlate.x / (mapWidth)
		distanceToPlate[plateIndex] = math.acos(math.min(1, math.max(-1, math.sin(lat1)*math.sin(lat2)+math.cos(lat1)*math.cos(lat2)*math.cos(lon2-lon1))))/thisPlate.mass
	end

	local nearestPlate = 10;
	local nearestPlateDist = 10000;
	for distIndex, thisDiscance in ipairs(distanceToPlate) do
		if (thisDiscance < nearestPlateDist) then
			nearestPlate = distIndex;
			nearestPlateDist = thisDiscance;
		end
	end
	
	plateMap[(x-1)*mapHeight + y - 1] = nearestPlate;
end

function AdjacentToPlate(x,y)
	currentPlate = PartOfPlate(x,y);
	if (IsAtPlateBoundary(x, y,currentPlate)) then
		info = GetPlateBoundaryInfo(x, y);
		biggest = 0;
		biggestIndex = -1;
		for infoIndex, thisInfo in ipairs(info) do
			if (infoIndex ~= currentPlate and thisInfo > biggest) then
				biggest = thisInfo;
				biggestIndex = infoIndex
			end
		end
		return biggestIndex;
	else
		return -1;
	end
end

function GetPlateBoundaryInfo(x, y)
	local info = {};
	for plateIndex, thisPlate in ipairs(plates) do
		info[plateIndex] = 0;
	end

	local index1 = PartOfPlate((x-1+(y%2))%mapWidth, y+1);
	if (info[index1] ~= nil) then
		info[index1] = info[index1]+1;
	end
	local index2 = PartOfPlate((x+(y%2))%mapWidth, y+1);
	if (info[index2] ~= nil) then
		info[index2] = info[index2]+1;
	end
	local index3 = PartOfPlate((x-1)%mapWidth, y);
	if (info[index3] ~= nil) then
		info[index3] = info[index3]+1;
	end
	local index4 = PartOfPlate((x+1)%mapWidth, y);
	if (info[index4] ~= nil) then
		info[index4] = info[index4]+1;
	end
	local index5 = PartOfPlate((x-1+(y%2))%mapWidth, y-1);
	if (info[index5] ~= nil) then
		info[index5] = info[index5]+1;
	end
	local index6 = PartOfPlate((x+(y%2))%mapWidth, y-1);
	if (info[index6] ~= nil) then
		info[index6] = info[index6]+1;
	end
	return info;
end

function NumAdjacentLandTiles(x, y, n, f, s, d)
	if (x < 0 or y < 0 or x >= mapWidth or y >= mapHeight) then return 0 end

	adjacentLandTiles = 0;
	if (y < mapHeight - 1) then
		height = GetHeight((x-1+(y%2))%mapWidth, y+1, n, f) + d;
		if (height > 0 + s) then
			adjacentLandTiles = adjacentLandTiles+1;
		end
		height = GetHeight((x+(y%2))%mapWidth, y+1, n, f) + d;
		if (height > 0 + s) then
			adjacentLandTiles = adjacentLandTiles+1;
		end
	end
	height = GetHeight((x-1)%mapWidth, y, n, f) + d;
	if (height > 0 + s) then
		adjacentLandTiles = adjacentLandTiles+1;
	end
	height = GetHeight((x+1)%mapWidth, y, n, f) + d;
	if (height > 0 + s) then
		adjacentLandTiles = adjacentLandTiles+1;
	end
	if (y > 1) then
		height = GetHeight((x-1+(y%2))%mapWidth, y-1, n, f) + d;
		if (height > 0 + s) then
			adjacentLandTiles = adjacentLandTiles+1;
		end
		height = GetHeight((x+(y%2))%mapWidth, y-1, n, f) + d;
		if (height > 0 + s) then
			adjacentLandTiles = adjacentLandTiles+1;
		end
	end

	return adjacentLandTiles;
end

function IsAtPlateBoundary(x, y,currentPlate)

	if (PartOfPlate((x-1+(y%2))%mapWidth, y+1) ~= currentPlate) then
		return true;
	end
	if (PartOfPlate((x+(y%2))%mapWidth, y+1) ~= currentPlate) then
		return true;
	end
	if (PartOfPlate((x-1)%mapWidth, y) ~= currentPlate) then
		return true;
	end
	if (PartOfPlate((x+1)%mapWidth, y) ~= currentPlate) then
		return true;
	end
	if (PartOfPlate(x-1+(y%2)%mapWidth, y-1) ~= currentPlate) then
		return true;
	end
	if (PartOfPlate((x+(y%2))%mapWidth, y-1) ~= currentPlate) then
		return true;
	end

	return false;
end

function GenerateCoasts(args)
	print("Setting coasts and oceans (MapGenerator.Lua)");
	local args = args or {};
	local bExpandCoasts = args.bExpandCoasts ~= false;
	local expansion_diceroll_table = args.expansion_diceroll_table or {4, 4};

	local shallowWater = GameDefines.SHALLOW_WATER_TERRAIN;
	local deepWater = GameDefines.DEEP_WATER_TERRAIN;

	for i, plot in Plots() do
		if(plot:IsWater()) then
			if(plot:IsAdjacentToLand()) then
				plot:SetTerrainType(shallowWater, false, false);
			else
				plot:SetTerrainType(deepWater, false, false);
			end
		end
	end

	if bExpandCoasts == false then
		return
	end
	
	print("Expanding coasts (MapGenerator.Lua)");
	for loop, iExpansionDiceroll in ipairs(expansion_diceroll_table) do
		local shallowWaterPlots = {};
		for i, plot in Plots() do
			if(plot:GetTerrainType() == deepWater and plates[PartOfPlate(plot:GetX(), plot:GetY())].terrainType ~= "Deep Ocean") then
				-- Chance for each eligible plot to become an expansion is 1 / iExpansionDiceroll.
				-- Default is two passes at 1/4 chance per eligible plot on each pass.
				if(plot:IsAdjacentToShallowWater() and Map.Rand(iExpansionDiceroll, "add shallows") == 0) then
					table.insert(shallowWaterPlots, plot);
				end
			end
		end
		for i, plot in ipairs(shallowWaterPlots) do
			plot:SetTerrainType(shallowWater, false, false);
		end
	end
end

function GeneratePlotTypes()

	local fractal_world = FractalWorld.Create();
	fractal_world:InitFractal{
		continent_grain = 4};

	local plotTypes = fractal_world:GeneratePlotTypes(args);

	SetPlotTypes(plotTypes);
	
	print("Removing Lakes")
	Map.RecalculateAreas();
	for x = 0, mapWidth-1, 1 do
		for y = 0, mapHeight-1, 1 do
			local plot = Map.GetPlot(x, y);
			if plot:IsLake() then
				plot:SetPlotType(PlotTypes.PLOT_LAND)
				print("Removing lake at " .. plot:GetX() .. " " .. plot:GetY())
			end
		end
	end

	GenerateCoasts(args);
end

function GenerateTerrain()
	print("Generating Terrain ...");

	-- Get Temperature setting input by user.
	local temp = ReadMapOption(2, 2, 4)
	if temp == 4 then
		temp = 1 + Map.Rand(2, "Random Temperature - Lua") + Map.Rand(2, "Random Temperature - Lua 2");
	end
	if (temp == 1) then
		print("Temperature option:  (1) Cool");
	elseif (temp == 2) then
		print("Temperature option:  (2) Temperate");
	else
		print("Temperature option:  (3) Hot");
	end
	
	local args = {
		temperature = temp
		};
	local terraingen = TerrainGenerator.Create(args);

	terrainTypes = terraingen:GenerateTerrain();

	SetTerrainTypes(terrainTypes);
	Map.RecalculateAreas();
	
	-- For debugging: terrain types
	str = "type2 = cbind("
	for x = 0, mapWidth-1, 1 do
	
		str = str .. "c("
		for y = mapHeight-1, 0, -1 do
			local plot = Map.GetPlot(x,y)
			if(plot:IsMountain()) then
				str = str .. 5 .. ","
			elseif(plot:IsHills()) then
				str = str .. 4 .. ","
			elseif(plot:GetTerrainType() == GameDefines.DEEP_WATER_TERRAIN) then
				str = str .. 1 .. ","
			elseif(plot:GetTerrainType() == GameDefines.SHALLOW_WATER_TERRAIN) then
				str = str .. 2 .. ","
			else
				str = str .. 3 .. ","
			end
			
		end
		str = string.sub(str, 1, -2) .. "),\n"
	end
	str = string.sub(str, 1, -3) .. "); plot_map(type2, title='Terrain')"

	print(str)
	
	--[[str = "type3 = cbind("
	for x = 0, mapWidth-1, 1 do
	
		str = str .. "c("
		for y = mapHeight-1, 0, -1 do
			local plot = Map.GetPlot(x,y)
			str = str .. plot:GetContinent() .. ","
		end
		str = string.sub(str, 1, -2) .. "),\n"
	end
	str = string.sub(str, 1, -3) .. "); plot_map(type3, title='Continents')"
	print(str)--]]--
	
	str = "type4 = cbind("
	for x = 0, mapWidth-1, 1 do
	
		str = str .. "c("
		for y = mapHeight-1, 0, -1 do
			local plot = Map.GetPlot(x,y)
			str = str .. plot:GetLandmass() .. ","
		end
		str = string.sub(str, 1, -2) .. "),\n"
	end
	str = string.sub(str, 1, -3) .. "); plot_map(type4, title='Landmasses')"
	print(str)
	
	str = "type5 = cbind("
	for x = 0, mapWidth-1, 1 do
	
		str = str .. "c("
		for y = mapHeight-1, 0, -1 do
			local plot = Map.GetPlot(x,y)
			str = str .. plot:GetArea() .. ","
		end
		str = string.sub(str, 1, -2) .. "),\n"
	end
	str = string.sub(str, 1, -3) .. "); plot_map(type5, title='Areas')"

	print(str)
end
------------------------------------------------------------------------------
-- Modified to reduce the amount of ice generated.
--
function FeatureGenerator:AddIceAtPlot(plot, iX, iY, lat)
	if(plot:CanHaveFeature(self.featureIce)) then
		if Map.IsWrapX() and (iY == 0 or iY == self.iGridH - 1) then
			plot:SetFeatureType(self.featureIce, -1)
		elseif Map.IsWrapX() and (iY == 1 or iY == self.iGridH - 2) then
			local rand = Map.Rand(100, "Add Ice Lua");
			if (rand <= 70) then
				plot:SetFeatureType(self.featureIce, -1);
			end
		elseif Map.IsWrapX() and (iY == 2 or iY == self.iGridH - 3) then
			local rand = Map.Rand(100, "Add Ice Lua");
			if (rand <= 40) then
				plot:SetFeatureType(self.featureIce, -1);
			end
		elseif Map.IsWrapX() and (iY == 3 or iY == self.iGridH - 4) then
			if plot:IsAdjacentToLand() == false then
				local rand = Map.Rand(100, "Add Ice Lua");
				if (rand <= 20) then
					plot:SetFeatureType(self.featureIce, -1);
				end
			end
		end
	end
end
------------------------------------------------------------------------------
-- Modified to make jungles and forests slightly less clumpy.
--
function AddFeatures()
	print("Adding Features ...");

	local args = {
		rainfall = rain,
		jungle_grain = 8,
		forest_grain = 8,
		clump_grain = 4,
		iJungleFactor = 6,
		iJunglePercent = 67,
		iForestPercent = 45,
		fMarshPercent = 18,
		iOasisPercent = 15
		};
	local featuregen = FeatureGenerator.Create(args);

	-- False parameter removes mountains from coastlines.
	featuregen:AddFeatures(true);
	
	local numatolls = 0
	for x = 0, mapWidth-1, 1 do
		for y = mapHeight-1, 0, -1 do
			local plot = Map.GetPlot(x,y)
			if(plot:GetFeatureType() == FeatureTypes.FEATURE_ATOLL) then
				numatolls = numatolls + 1
			end
		end
	end
	print("Number of Atolls", numatolls)
end

------------------------------------------------------------------------------
function StartPlotSystem()
	-- Get Resources setting input by user.
	local res = ReadMapOption(5, 2, 6)
	-- VP 5.5.1's IsTropical treats Random rainfall as Normal. Continental
	-- Drift already resolved the roll when generating terrain. Reuse it for
	-- VP's resource eligibility without consuming another random number.
	local originalIsTropical = IsTropical
	if ReadMapOption(3, 2, 4) == 4 and (rain == 1 or rain == 3) then
		IsTropical = function(y)
			local _, height = Map.GetGridSize()
			local lat = math.abs(height / 2 - (y >= height / 2 and y or y + 1)) / (height / 2)
			return lat <= (rain == 1 and 0.10 or 0.25)
		end
	end
	if res == 6 then
		res = 1 + Map.Rand(5, "Random Resources Option - Lua");
	end

	-- VP 5.5.1 caches IsModActive results once per map generation.
	-- Keep VP's own mod detection and cache; do not override ASP methods.
	print("Creating start plot database.");
	local start_plot_database = AssignStartingPlots.Create()

	-- Even More Resources places each of its bonus resources with its own
	-- ProcessResourceList call, so only those calls are thinned out.
	local modBonusPercent = MOD_BONUS_PERCENT[ReadMapOption(18, MOD_BONUS_DEFAULT, #MOD_BONUS_PERCENT)]
	print("Even More Resources bonus amount (%):", modBonusPercent)
	local modBonusIDs = {}
	for _, name in ipairs({"coconut", "hardwood", "lead", "pineapple", "potato", "rubber", "sulfur", "titanium"}) do
		local id = start_plot_database[name .. "_ID"]
		if id then modBonusIDs[id] = true end
	end
	local originalProcessResourceList = start_plot_database.ProcessResourceList
	start_plot_database.ProcessResourceList = function(self, frequency, layer, plotList, resources)
		if modBonusIDs[resources[1][1]] then frequency = frequency * 100 / modBonusPercent end
		return originalProcessResourceList(self, frequency, layer, plotList, resources)
	end

	local startPlacement = ReadMapOption(16, 4, 5)
	if startPlacement ~= 1 and startPlacement ~= 2 and startPlacement ~= 3
	and startPlacement ~= 4 and startPlacement ~= 5 then
		startPlacement = 4
	end
	-- Option 5 is Random. Resolve it first so the selected method is also used by
	-- the AI map-hint logic below. (The original script's random branch was later
	-- overwritten by its fallback branch.)
	if startPlacement == 5 then
		startPlacement = 1 + Map.Rand(4, "Random Start Placement");
	end

	local divMethod = nil
	if startPlacement == 1 then			-- Biggest Landmass
		divMethod = 1
	elseif startPlacement == 2 then		-- Any Continents
		divMethod = 2
	elseif startPlacement == 3 then		-- Start Anywhere
		divMethod = 3
	elseif startPlacement == 4 then		-- Furthest from Others
		-- Use the whole-map rectangular regional division, then replace the
		-- per-region start finder below with a maximin-distance selector.
		divMethod = 3
	else								-- Fallback
		divMethod = 2
	end
	print("Start placement method:						", startPlacement);

	local largestLand = Map.FindBiggestArea(false)
	if startPlacement == 1 then
		-- Biggest Landmass placement
		if largestLand:GetNumTiles() < 0.25 * Map.GetLandPlots() then
			print("AI Map Strategy - Offshore expansion with navy bias")
			-- Tell the AI that we should treat this as a offshore expansion map with naval bias
			Map.ChangeAIMapHint(4+1)
		else
			print("AI Map Strategy - Offshore expansion")
			-- Tell the AI that we should treat this as a offshore expansion map
			Map.ChangeAIMapHint(4)
		end
	elseif startPlacement == 2 then
		-- Any Continents placement
		if largestLand:GetNumTiles() < 0.25 * Map.GetLandPlots() then
			print("AI Map Strategy - Offshore expansion with navy bias")
			-- Tell the AI that we should treat this as a offshore expansion map with naval bias
			Map.ChangeAIMapHint(4+1)
		else
			print("AI Map Strategy - Normal")
		end
	elseif startPlacement == 3 or startPlacement == 4 then
		-- Start Anywhere / Furthest from Others placement
		if largestLand:GetNumTiles() < 0.25 * Map.GetLandPlots() then
			print("AI Map Strategy - Navy bias")
			-- Tell the AI that we should treat this as a map with naval bias
			Map.ChangeAIMapHint(1)
		else
			print("AI Map Strategy - Normal")
		end
	else
		print("AI Map Strategy - Normal")
	end

	print("Dividing the map into Regions.");
	-- Regional Division Method 2: Continental
	local args = {
		method = divMethod,
		resources = res,
		};
	start_plot_database:GenerateRegions(args)

	print("Choosing start locations for civilizations.");

	-- -------------------------------------------------------------------------
	-- Furthest from Others (Start Placement option 4)
	--
	-- Keep VP's normal whole-map regional division, terrain classification,
	-- start-quality evaluation, normalization, civ biases and resource logic.
	-- Only replace the RECTANGULAR start finder: inside each globally distributed
	-- region, choose the acceptable plot whose distance to its nearest already-
	-- chosen major-civ start is as large as possible (maximin). Start quality is
	-- used as the tie-breaker. This strongly favors global dispersion while
	-- preserving VP's "one start per balanced region" contract.
	-- -------------------------------------------------------------------------
	if startPlacement == 4 then
		local originalFindStartWithoutRegardToAreaID = start_plot_database.FindStartWithoutRegardToAreaID

		start_plot_database.FindStartWithoutRegardToAreaID = function(self, iRegionID, bForcedCoastal)
			local iW, iH = Map.GetGridSize()
			local region = self.regionData[iRegionID]
			local iWestX, iSouthY = region[1], region[2]
			local iWidth, iHeight = region[3], region[4]
			local eRegion = self.regionTypes[iRegionID]

			local eligible = {}
			local fallback = {}

			-- Gather every valid land start candidate in this region, regardless of
			-- which landmass/Area it belongs to. This removes the vanilla behavior
			-- that first picks the most fertile Area inside a rectangular region.
			for regionY = 0, iHeight - 1 do
				for regionX = 0, iWidth - 1 do
					local x = (regionX + iWestX) % iW
					local y = (regionY + iSouthY) % iH
					local pPlot = Map.GetPlot(x, y)
					local ePlot = pPlot:GetPlotType()

					if ePlot == PlotTypes.PLOT_HILLS or ePlot == PlotTypes.PLOT_LAND then
						-- MapmakerUtilities' GetLuaPlotIndexFromCoordinates is not global in a map-script override.
						local iPlotID = y * iW + x + 1
						-- Preserve VP's normal coastal-adjacency rule and the map option
						-- that can force salt-water coastal starts.
						if not self.playerCollisionData[iPlotID] and not self.plotDataIsNextToCoast[iPlotID]
						and (not bForcedCoastal or self.plotDataIsCoastal[iPlotID]) then
							local score, meetsMinimums = self:EvaluateCandidatePlot(iPlotID, eRegion)
							local entry = {x = x, y = y, score = score}
							if meetsMinimums then
								table.insert(eligible, entry)
							else
								table.insert(fallback, entry)
							end
						end
					end
				end
			end

			local function nearestStartDistance(candidate)
				local nearest = nil
				for _, startData in pairs(self.startingPlots) do
					if startData and startData[1] ~= nil and startData[2] ~= nil then
						local d = Map.PlotDistance(candidate.x, candidate.y, startData[1], startData[2])
						if nearest == nil or d < nearest then
							nearest = d
						end
					end
				end
				-- No previous start exists for the first region. In that case all
				-- candidates are tied on distance and normal VP quality decides.
				return nearest or 1000000
			end

			local function chooseMaximin(list)
				local best = nil
				local bestDistance = -1
				local bestScore = -1000000
				for _, candidate in ipairs(list) do
					local d = nearestStartDistance(candidate)
					if d > bestDistance or (d == bestDistance and candidate.score > bestScore) then
						best = candidate
						bestDistance = d
						bestScore = candidate.score
					end
				end
				return best, bestDistance
			end

			local chosen, chosenDistance = chooseMaximin(eligible)
			if not chosen then
				chosen, chosenDistance = chooseMaximin(fallback)
			end

			if chosen then
				self.startingPlots[iRegionID] = {chosen.x, chosen.y, chosen.score}
				self:PlaceImpactAndRipples(chosen.x, chosen.y)
				print("Furthest Start - Region", iRegionID,
					"Plot", chosen.x, chosen.y,
					"Nearest major distance", chosenDistance,
					"VP quality score", chosen.score)
				return false
			end

			-- Extremely pathological region (for example forced coast with no coast):
			-- let VP's original fallback/terraform logic handle it safely.
			return originalFindStartWithoutRegardToAreaID(self, iRegionID, bForcedCoastal)
		end
	end

	-- Forcing starts along the ocean.
	local coastalStarts = ReadMapOption(15, 1, 3);
	if coastalStarts == 3 then
		coastalStarts = 1 + Map.Rand(2, "Random Coastal Starts");
	end
	print("Coastal Starts Option", coastalStarts);
	local args = {mustBeCoast = (coastalStarts == 2) };
	start_plot_database:ChooseLocations(args)

	print("Normalizing start locations and assigning them to Players.");
	start_plot_database:BalanceAndAssign()

	print("Placing Natural Wonders.");
	start_plot_database:PlaceNaturalWonders()

	-- Shared deterministic land/coast reachability. No ocean, ice or mountain crossing.
	-- Returns, for each plot, the start that reaches it first and the path length.
	-- With byComponent, starts connected to each other all share the same owner.
	local iW, iH = Map.GetGridSize()
	local n = iW * iH
	local function indexOf(x, y) return y * iW + x + 1 end
	local function coords(i) return (i - 1) % iW, math.floor((i - 1) / iW) end
	local function buildReachability(starts, byComponent)
		local passable, owner, distance, queue = {}, {}, {}, {}
		for i = 1, n do
			local x, y = coords(i)
			local p = Map.GetPlot(x, y)
			if not p:IsMountain() and not p:IsImpassable() and p:GetFeatureType() ~= FeatureTypes.FEATURE_ICE
			and (not p:IsWater() or p:GetTerrainType() == TerrainTypes.TERRAIN_COAST) then passable[i] = true end
		end
		local head, tail = 1, 0
		local function expand()
			while head <= tail do
				local i = queue[head]; head = head + 1
				local x, y = coords(i)
				for direction = 0, 5 do
					local p = Map.PlotDirection(x, y, direction)
					if p then
						local j = indexOf(p:GetX(), p:GetY())
						if passable[j] and not owner[j] then
							owner[j], distance[j] = owner[i], distance[i] + 1
							tail = tail + 1; queue[tail] = j
						end
					end
				end
			end
		end
		for r, start in ipairs(starts) do
			local i = indexOf(start[1], start[2])
			if passable[i] and not owner[i] then
				owner[i], distance[i] = r, 0
				tail = tail + 1; queue[tail] = i
				if byComponent then expand() end
			end
		end
		expand()
		return owner, distance
	end
	local owner, ownerDistance = buildReachability(start_plot_database.startingPlots)

	-- -------------------------------------------------------------------------
	-- City-State Placement option 17
	--
	-- Normal:
	--   Leave Vox Populi's city-state placement completely untouched.
	--
	-- Scattered:
	--   Keep VP's normal city-state eligibility rules (land only, no mountains,
	--   avoid ice, avoid overly fertile major-civ sites, respect major-civ /
	--   natural-wonder / city-state impact zones), but choose the actual city-
	--   state plots globally with a greedy maximin algorithm.
	--
	--   First CS  = valid plot farthest from the nearest major-civ start.
	--   Later CS  = valid plot maximizing its distance to the nearest already
	--               placed city-state.
	--   Tie-break = farther from the nearest major-civ start, then plot index.
	--
	-- This makes "Scattered" independent of the major-civ Start Placement mode.
	-- -------------------------------------------------------------------------
	local cityStatePlacement = ReadMapOption(17, 2, 2)
	if cityStatePlacement ~= 1 and cityStatePlacement ~= 2 then
		cityStatePlacement = 2
	end
	print("City-State Placement option:					", cityStatePlacement);

	if cityStatePlacement == 2 then
		start_plot_database.PlaceCityStates = function(self)
			print("Map Generation - Choosing sites for City States (Scattered maximin)");

			-- Run VP's assignment pass for compatibility with the rest of ASP.
			-- Actual region numbers are updated below to match the plots we choose.
			self:AssignCityStatesToRegionsOrToUninhabited();
			local world = GameInfo.Worlds[Map.GetWorldSize()]
			local minorRange = world and world.MinDistanceCityStates or 0
			local majorRange = world and world.MinDistanceCities or 0
			local defaultRange = GameDefines.MIN_CITY_RANGE or 3
			local minimumDistance = math.max(4, (minorRange > 0 and minorRange or defaultRange) + 1, (majorRange > 0 and majorRange or defaultRange) + 1)
			local iW, iH = Map.GetGridSize();
			local wrapX = Map.IsWrapX();
			local wrapY = Map.IsWrapY();

			local majorStarts = {};
			for _, startData in ipairs(self.startingPlots) do
				if startData and startData[1] ~= nil and startData[2] ~= nil then
					table.insert(majorStarts, {startData[1], startData[2]});
				end
			end

			local function nearestMajorDistance(x, y)
				local nearest = nil;
				for _, major in ipairs(majorStarts) do
					local d = Map.PlotDistance(x, y, major[1], major[2]);
					if nearest == nil or d < nearest then
						nearest = d;
					end
				end
				return nearest or Map.MaxPlotDistance();
			end

			local function coordinateInRegion(value, startValue, length, mapSize, wraps)
				if length >= mapSize then
					return true;
				end
				if wraps then
					return ((value - startValue) % mapSize) < length;
				end
				return value >= startValue and value < startValue + length;
			end

			local function regionForPlot(x, y)
				local pPlot = Map.GetPlot(x, y);
				for regionNumber, region in ipairs(self.regionData) do
					local inX = coordinateInRegion(x, region[1], region[3], iW, wrapX);
					local inY = coordinateInRegion(y, region[2], region[4], iH, wrapY);
					if inX and inY then
						local areaID = region[5];
						if areaID == -1 then
							return regionNumber;
						elseif self.bArea and pPlot:GetArea() == areaID then
							return regionNumber;
						elseif not self.bArea and pPlot:GetLandmass() == areaID then
							return regionNumber;
						end
					end
				end
				return -1;
			end

			-- Build the candidate pool before any CS is placed. Rescue may relax
			-- major and CS impact buffers, but never legal center distances,
			-- natural wonder protection or VP's other eligibility rules.
			local candidates = {};
			local wonderBuffer = {}
			for i = 1, iW * iH do
				local x, y = coords(i)
				local p = Map.GetPlot(x, y)
				if p:IsNaturalWonder(true) then
					wonderBuffer[i] = true
					for nearby in Plot_GetPlotsInCircle(p, 4) do
						wonderBuffer[nearby:GetIndex() + 1] = true
					end
				end
			end
			for y = 0, iH - 1 do
				for x = 0, iW - 1 do
					local plotIndex = y * iW + x + 1
					local normal = self.impactData[ImpactLayers.LAYER_CITY_STATE][plotIndex] == 0
					if not wonderBuffer[plotIndex]
					and self:CanPlaceCityStateAt(x, y, -1, true, false) then
						-- Same 1-based Lua plot index used by ASP's collision/impact tables.
						table.insert(candidates, {
							normal = normal, isolated = not owner[plotIndex],
							index = plotIndex,
							x = x,
							y = y,
							majorDistance = nearestMajorDistance(x, y),
						});
					end
				end
			end
			print("Scattered CS candidate plots:", #candidates);

			-- candidate.csDistance stores the distance to the nearest already-placed
			-- city-state. It is updated incrementally after every placement, avoiding
			-- an expensive full CS-to-candidate distance rescan on Huge maps.
			local function chooseBestCandidate(phase)
				local best, bestDistance, bestMajorDistance = nil, -1, -1
				for _, candidate in ipairs(candidates) do
					local normal = candidate.normal and self.impactData[ImpactLayers.LAYER_CITY_STATE][candidate.index] == 0
					local legal = candidate.majorDistance >= minimumDistance
						and (not candidate.csDistance or candidate.csDistance >= minimumDistance)
					if legal and not self.playerCollisionData[candidate.index]
					and (phase >= 2 or normal)
					and (phase ~= 2 or candidate.isolated) then
						local primaryDistance = candidate.csDistance or candidate.majorDistance
						-- Rescue prefers isolated islands, then distance from majors.
						if phase >= 2 then primaryDistance = candidate.majorDistance end
						local isolatedBetter = phase >= 2 and best and candidate.isolated and not best.isolated
						local comparable = phase == 1 or not best or candidate.isolated == best.isolated
						if not best or isolatedBetter or (comparable and (primaryDistance > bestDistance
							or (primaryDistance == bestDistance and candidate.majorDistance > bestMajorDistance)
							or (primaryDistance == bestDistance and candidate.majorDistance == bestMajorDistance and candidate.index < best.index))) then
							best, bestDistance, bestMajorDistance = candidate, primaryDistance, candidate.majorDistance
						end
					end
				end
				return best, bestDistance
			end

			local function updateNearestCityStateDistances(newX, newY)
				for _, candidate in ipairs(candidates) do
					local d = Map.PlotDistance(candidate.x, candidate.y, newX, newY);
					if candidate.csDistance == nil or d < candidate.csDistance then
						candidate.csDistance = d;
					end
				end
			end

			for csNumber = 1, self.iNumCityStates do
				local chosen, nearestDistance, usedPhase
				for phase = 1, 3 do
					chosen, nearestDistance = chooseBestCandidate(phase)
					if chosen then usedPhase = phase; break end
				end
				if not chosen then
					local remaining = self.iNumCityStates - csNumber + 1;
					self.iNumCityStatesDiscarded = self.iNumCityStatesDiscarded + remaining;
					print("ALERT: Scattered CS placement ran out of valid sites. Discarding", remaining, "city states.");
					break;
				end

				local x, y = chosen.x, chosen.y;
				local actualNearestCS = chosen.csDistance
				if usedPhase > 1 then print("Scattered CS rescue", csNumber, "phase", usedPhase, "isolated", chosen.isolated, "minimum center distance", minimumDistance) end
				local regionNumber
				if startPlacement == 3 or startPlacement == 4 then
					regionNumber = owner[chosen.index] or -1
				else
					regionNumber = chosen.isolated and -1 or regionForPlot(x, y)
				end

				-- Make the recorded region correspond to the actual scattered location,
				-- so VP's later regional-luxury logic remains coherent.
				self.city_state_region_assignments[csNumber] = regionNumber;
				self.cityStatePlots[csNumber] = {x, y, regionNumber};
				self.city_state_validity_table[csNumber] = true;

				local cityStateID = csNumber + GameDefines.MAX_MAJOR_CIVS - 1;
				local cityState = Players[cityStateID];
				local csStartPlot = Map.GetPlot(x, y);
				cityState:SetStartingPlot(csStartPlot);

				self:GenerateLuxuryPlotListsAtCitySite(x, y, 1, true);
				self:PlaceResourceImpact(x, y, ImpactLayers.LAYER_CITY_STATE, 4);
				self:PlaceResourceImpact(x, y, ImpactLayers.LAYER_LUXURY, 3);
				self:PlaceResourceImpact(x, y, ImpactLayers.LAYER_BONUS, 3);
				self:PlaceResourceImpact(x, y, ImpactLayers.LAYER_FISH, 3);
				self:PlaceResourceImpact(x, y, ImpactLayers.LAYER_MARBLE, 3);
				self:PlaceResourceImpact(x, y, ImpactLayers.LAYER_IVORY, 3);

				if cityState:GetMinorCivTrait() == MinorCivTraitTypes.MINOR_CIV_TRAIT_MILITARISTIC then
					self:PlaceStrategicResourceImpact(x, y, 0);
				else
					self:PlaceStrategicResourceImpact(x, y, 3);
				end

				self.playerCollisionData[chosen.index] = true;
				updateNearestCityStateDistances(x, y);

				if csNumber == 1 then
					print("Scattered CS", csNumber, "Plot", x, y,
						"Nearest major distance", chosen.majorDistance,
						"Region", regionNumber);
				else
					print("Scattered CS", csNumber, "Plot", x, y,
						"Nearest CS distance", actualNearestCS or nearestDistance,
						"Nearest major distance", chosen.majorDistance,
						"Region", regionNumber);
				end
			end
		end
	end

	-- -------------------------------------------------------------------------
	-- Map-script-only safeguard for luxury terrain validity.
	--
	-- VP can occasionally feed PlaceSpecificNumberOfResources() a plot list
	-- created for a different luxury type during fallback placement. If a
	-- coastal luxury supplied the list, a land luxury could otherwise be placed
	-- on water. We do NOT modify VP: this wraps only this map script's ASP
	-- instance and filters luxury candidate lists before VP consumes them.
	-- -------------------------------------------------------------------------
	local function isValidLuxuryPlot(self, resourceID, plotIndex)
		local isWaterLuxury =
			resourceID == self.whale_ID or
			resourceID == self.pearls_ID or
			resourceID == self.crab_ID or
			resourceID == self.coral_ID
		local plot = Map.GetPlot(coords(plotIndex))
		local valid = plot and plot:IsWater() == isWaterLuxury
			and not self.playerCollisionData[plotIndex]
			and not plot:IsMountain() and not plot:IsNaturalWonder(true)
		if valid and isWaterLuxury then
			valid = plot:GetTerrainType() == TerrainTypes.TERRAIN_COAST and not plot:IsLake()
				and plot:GetFeatureType() ~= FeatureTypes.FEATURE_ICE
				and plot:GetFeatureType() ~= FeatureTypes.FEATURE_ATOLL and plot:IsAdjacentToLand()
		end
		return valid
	end
	do
		local originalPlaceSpecificNumberOfResources = start_plot_database.PlaceSpecificNumberOfResources
		local originalSiteLists = start_plot_database.GenerateLuxuryPlotListsAtCitySite
		local siteCategories, categoryCache = setmetatable({}, {__mode = "k"}), {}
		start_plot_database.GenerateLuxuryPlotListsAtCitySite = function(self, x, y, radius, removeIce)
			local lists = originalSiteLists(self, x, y, radius, removeIce)
			if not removeIce then
				for category, list in pairs(lists) do siteCategories[list] = category end
			end
			return lists
		end

		start_plot_database.PlaceSpecificNumberOfResources = function(self, resourceID, quantity, amount, ratio, impactLayer, minRadius, maxRadius, plotList)
			if plotList and Game.GetResourceUsageType(resourceID) == ResourceUsageTypes.RESOURCEUSAGE_LUXURY then
				-- The VP emergency start fallback can pass a category belonging
				-- to another luxury. Reject mismatched lists even in native start modes.
				local category = siteCategories[plotList]
				if category then
					local allowed = categoryCache[resourceID]
					if not allowed then
						allowed = {}
						for _, t in ipairs(self:GetIndicesForLuxuryType(resourceID)) do allowed[t] = true end
						categoryCache[resourceID] = allowed
					end
					if not allowed[category] then return amount end
				end
				local filteredList

				for pos, plotIndex in ipairs(plotList) do
					local valid = isValidLuxuryPlot(self, resourceID, plotIndex)
					if not valid and not filteredList then
						filteredList = {}
						for j = 1, pos - 1 do filteredList[j] = plotList[j] end
					elseif valid and filteredList then filteredList[#filteredList + 1] = plotIndex end
				end
				plotList = filteredList or plotList
			end

			return originalPlaceSpecificNumberOfResources(
				self, resourceID, quantity, amount, ratio,
				impactLayer, minRadius, maxRadius, plotList
			)
		end
	end

	-- -------------------------------------------------------------------------
	-- Regional luxuries: Vox Populi's own amounts and random placement, limited
	-- to plots the capital can reach by land and coastal water, never across the ocean.
	-- -------------------------------------------------------------------------
	do
		local db = start_plot_database
		local part = buildReachability(db.startingPlots, true)
		local function reachable(r, i)
			return part[i] ~= nil and part[i] == part[indexOf(db.startingPlots[r][1], db.startingPlots[r][2])]
		end
		local function filter(list, r)
			local kept = {}
			for _, i in ipairs(list) do
				if reachable(r, i) then kept[#kept + 1] = i end
			end
			return kept
		end
		-- Every reachable plot, inside the region or not.
		local function reachablePlots(r)
			local plots = {}
			for i = 1, n do
				if reachable(r, i) and not db.playerCollisionData[i] then plots[#plots + 1] = i end
			end
			return plots
		end
		local function merge(lists, id)
			local merged, seen = {}, {}
			for _, t in ipairs(db:GetIndicesForLuxuryType(id)) do
				for _, i in ipairs(lists[t]) do
					if not seen[i] then seen[i] = true; merged[#merged + 1] = i end
				end
			end
			table.sort(merged)
			return merged
		end

		-- Near: plots this capital reaches before any other, even outside its region.
		local near = ReadMapOption(19, 1, 2) == 1
		print("Regional Luxuries option:", near and "Near" or "Standard")
		local originalListsInRegion = db.GenerateLuxuryPlotListsInRegion
		local function regionLists(r)
			if not near then return originalListsInRegion(db, r) end
			local plots = {}
			for i = 1, n do
				if owner[i] == r and ownerDistance[i] <= REGIONAL_LUXURY_MAX_DISTANCE and not db.playerCollisionData[i] then plots[#plots + 1] = i end
			end
			return db:GenerateResourcePlotListsFromSpecificPlots(plots)
		end

		-- 1 = safest; one more than the last level = no better than being ours first.
		-- Straight line to the rivals, so one across a strait counts; path length for us.
		local function safetyTier(r, i, ownDistance)
			local x, y = coords(i)
			local rival = math.huge
			for other, start in ipairs(db.startingPlots) do
				if other ~= r then rival = math.min(rival, Map.PlotDistance(x, y, start[1], start[2])) end
			end
			for tier, limit in ipairs(REGIONAL_LUXURY_SAFETY) do
				if rival >= limit[1] and rival - ownDistance >= limit[2] then return tier end
			end
			return #REGIONAL_LUXURY_SAFETY + 1
		end

		-- Luxury type: VP's draw, without the types that lack reachable plots.
		-- level 1 = enough plots in the region (Near: close enough), 2 = counting any reachable plot of the map.
		-- startCopies = copies the type must be able to receive around the capital.
		local level, regionPlots, startCopies, sitePlots
		local function hasRoom(r, id)
			local lists = regionPlots[level]
			if not lists then
				if level == 2 then lists = db:GenerateResourcePlotListsFromSpecificPlots(reachablePlots(r))
				else lists = regionLists(r) end
				regionPlots[level] = lists
			end
			local needed = db:GetRegionLuxuryTargetNumbers()[db.iNumCivs] + (db.legStart and 3 or 2)
			if db.luxuryDensity == 1 then needed = needed - 2 elseif db.luxuryDensity > 2 then needed = needed + 2 end
			local spaced = {}
			for _, i in ipairs(merge(lists, id)) do
				if reachable(r, i) then
					-- VP keeps regional luxuries up to 2 plots apart.
					local x, y = coords(i)
					local free = true
					for _, j in ipairs(spaced) do
						local jx, jy = coords(j)
						if Map.PlotDistance(x, y, jx, jy) <= 2 then free = false; break end
					end
					if free then spaced[#spaced + 1] = i end
					if #spaced >= needed then return true end
				end
			end
			return false
		end
		local function hasStartPlots(r, id)
			if startCopies == 0 then return true end
			-- Never share a luxury between regions just to get start copies.
			if db.luxury_assignment_count[id] >= db:GetLuxuriesSplitCap() then return false end
			-- Same three rings as VP's start placement.
			local start = db.startingPlots[r]
			sitePlots = sitePlots or db:GenerateLuxuryPlotListsAtCitySite(start[1], start[2], 3, false)
			local free = 0
			for _, i in ipairs(merge(sitePlots, id)) do
				if reachable(r, i) and isValidLuxuryPlot(db, id, i) and Map.GetPlot(coords(i)):GetResourceType() == -1 then
					free = free + 1
				end
			end
			return free >= startCopies
		end
		local originalIsGood = db.IsSpecificLuxuryGoodForRegion
		db.IsSpecificLuxuryGoodForRegion = function(self, id, r)
			return originalIsGood(self, id, r) and hasStartPlots(r, id) and hasRoom(r, id)
		end
		local originalAssign = db.AssignLuxuryToRegion
		db.AssignLuxuryToRegion = function(self, r)
			regionPlots, sitePlots = {}, nil
			local function anyGood(weights)
				for _, entry in ipairs(weights or {}) do
					if entry[2] > 0 and self.luxury_assignment_count[entry[1]] < self:GetLuxuriesSplitCap()
					and self:IsSpecificLuxuryGoodForRegion(entry[1], r) then return true end
				end
				return false
			end
			local weights = self.luxury_region_weights[self.regionTypes[r]] or self.luxury_fallback_weights
			-- All start copies first, then fewer, then none. When the region's own types
			-- cannot, VP's draw falls back to every luxury type by itself.
			for copies = self.legStart and 3 or 2, 0, -1 do
				startCopies = copies
				level = 1
				if anyGood(weights) then break end
				level = 2
				if anyGood(weights) or anyGood(self.luxury_fallback_weights) then break end
			end
			return originalAssign(self, r)
		end

		-- As in VP's own files: VP is not a global of the map script in game.
		local VP = MapModData and MapModData.VP or VP;
		-- A region can be forest while its start is all tundra. Read the land of the
		-- three rings around the start, never the settler's plot alone.
		local function startLuxuryType(r)
			local land, cold, desert = 0, 0, 0
			for plot in Plot_GetPlotsInCircle(Map.GetPlot(db.startingPlots[r][1], db.startingPlots[r][2]), 3) do
				-- Water and mountains can never hold a land luxury.
				if not plot:IsWater() and not plot:IsMountain() then
					local terrain = plot:GetTerrainType()
					land = land + 1
					if terrain == TerrainTypes.TERRAIN_TUNDRA or terrain == TerrainTypes.TERRAIN_SNOW then cold = cold + 1
					elseif terrain == TerrainTypes.TERRAIN_DESERT then desert = desert + 1 end
				end
			end
			if land > 0 and cold * 2 >= land then return VP.GameInfoTypes.REGION_TUNDRA end
			if land > 0 and desert * 2 >= land then return VP.GameInfoTypes.REGION_DESERT end
			return db.regionTypes[r]
		end
		-- Region types are replaced only while regional luxuries are drawn: VP sorts by
		-- type, so cold starts also choose with the tundra regions, before the others.
		local originalAssignRoles = db.AssignLuxuryRoles
		db.AssignLuxuryRoles = function(self)
			local regionTypes, startTypes = self.regionTypes, {}
			for r = 1, #regionTypes do startTypes[r] = startLuxuryType(r) end
			self.regionTypes = startTypes
			originalAssignRoles(self)
			self.regionTypes = regionTypes
		end

		local originalPlaceLuxuries = db.PlaceLuxuries
		local startPass = false
		db.PlaceLuxuries = function(self)
			startPass = true
			-- A city-state cut off from its region's capital must not receive that region's luxury.
			for cs = 1, self.iNumCityStates do
				local r = self.city_state_region_assignments[cs]
				if self.city_state_validity_table[cs] and r > 0
				and not reachable(r, indexOf(self.cityStatePlots[cs][1], self.cityStatePlots[cs][2])) then
					self.city_state_region_assignments[cs] = -1
				end
			end
			originalPlaceLuxuries(self)
		end

		local startRegion = {}
		for r, start in ipairs(db.startingPlots) do startRegion[indexOf(start[1], start[2])] = r end
		local mismatched, owed = setmetatable({}, {__mode = "k"}), {}
		local originalListsAtSite = db.GenerateLuxuryPlotListsAtCitySite
		db.GenerateLuxuryPlotListsAtCitySite = function(self, x, y, radius, removeIce)
			local lists = originalListsAtSite(self, x, y, radius, removeIce)
			local r = startRegion[indexOf(x, y)]
			if startPass and r and not removeIce then
				for _, list in pairs(lists) do mismatched[list] = r end
				for _, t in ipairs(self:GetIndicesForLuxuryType(self.region_luxury_assignment[r])) do
					lists[t] = filter(lists[t], r)
				end
			end
			return lists
		end

		-- VP reads the lists category by category, the last one only if copies are
		-- still missing: that is when plots outside the region are used.
		local lastList = {}
		db.GenerateLuxuryPlotListsInRegion = function(self, r)
			startPass = false
			local lists = regionLists(r)
			local types = self:GetIndicesForLuxuryType(self.region_luxury_assignment[r])
			lastList = {r = r, lists = lists}
			for _, t in ipairs(types) do
				lists[t] = filter(lists[t], r)
				lastList.list = lists[t]
			end
			return lists
		end
		local originalPlace = db.PlaceSpecificNumberOfResources
		-- Near: VP's two passes over its shuffled lists, once per safety level.
		local function placeSafest(self, id, quantity, left, layer, minRadius, maxRadius)
			local r, tiers = lastList.r, {}
			for _, t in ipairs(self:GetIndicesForLuxuryType(id)) do
				for _, i in ipairs(lastList.lists[t]) do tiers[i] = tiers[i] or safetyTier(r, i, ownerDistance[i]) end
			end
			for tier = 1, #REGIONAL_LUXURY_SAFETY + 1 do
				for _, ratio in ipairs({0.25, 1}) do
					for _, t in ipairs(self:GetIndicesForLuxuryType(id)) do
						local plots = {}
						for _, i in ipairs(lastList.lists[t]) do
							if tiers[i] == tier then plots[#plots + 1] = i end
						end
						if left > 0 then left = originalPlace(self, id, quantity, left, ratio, layer, minRadius, maxRadius, plots) end
					end
				end
			end
			return left
		end
		db.PlaceSpecificNumberOfResources = function(self, id, quantity, amount, ratio, layer, minRadius, maxRadius, list)
			if list and mismatched[list] then
				-- VP's last resort puts a missing start copy on terrain meant for another
				-- luxury. Place that copy in the region instead.
				owed[mismatched[list]] = 1
				return amount
			end
			local r = lastList.r
			local regional = r and id == self.region_luxury_assignment[r] and layer == ImpactLayers.LAYER_LUXURY and not startPass
			if regional and owed[r] then
				amount = amount + owed[r]
				owed[r] = nil
			end
			local left
			if regional and near then
				-- The first call does all the work; VP's next ones have nothing left to try.
				if lastList.done then return amount end
				lastList.done = true
				left = placeSafest(self, id, quantity, amount, layer, minRadius, maxRadius)
				if left == 0 then return left end
			else
				left = originalPlace(self, id, quantity, amount, ratio, layer, minRadius, maxRadius, list)
				if not (regional and left > 0 and ratio == 1 and list == lastList.list) then return left end
			end
			local _, distance = buildReachability({self.startingPlots[r]})
			local nearest = merge(self:GenerateResourcePlotListsFromSpecificPlots(reachablePlots(r)), id)
			local tiers = {}
			if near then
				for _, i in ipairs(nearest) do tiers[i] = safetyTier(r, i, distance[i]) + (owner[i] == r and 0 or 1) end
			end
			table.sort(nearest, function(a, b)
				if tiers[a] ~= tiers[b] then return tiers[a] < tiers[b] end
				if distance[a] ~= distance[b] then return distance[a] < distance[b] end
				return a < b
			end)
			local missing = left
			left = originalPlace(self, id, quantity, left, 1, layer, minRadius, maxRadius, nearest)
			print("Regional luxury outside its region", r, id, "missing", missing, "placed", missing - left)
			if left > 0 then
				-- No plot left at VP's spacing: closer together rather than lost.
				left = originalPlace(self, id, quantity, left, 1, ImpactLayers.LAYER_NONE, 0, 0, nearest)
				print("Regional luxury without spacing", r, id, "still missing", left)
			end
			return left
		end
	end

	print("Placing Resources and City States.");
	start_plot_database:PlaceResourcesAndCityStates()
	IsTropical = originalIsTropical
end
--]]--