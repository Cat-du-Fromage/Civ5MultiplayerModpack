-- ============================================================
-- AUTHORITY REWORK (VP 5.5.1)
-- Internal names: opener POLICY_HONOR, Imperium POLICY_DISCIPLINE, Administration POLICY_WARRIOR_CODE,
-- Militarism POLICY_MILITARY_TRADITION, Dominance POLICY_MILITARY_CASTE, Honor POLICY_PROFESSIONAL_ARMY
-- Only the differences with VP are listed. Prerequisites and grid positions are already the wanted ones.
-- ============================================================

-- Scaler: the 5 inner policies only (opener and finisher have no PolicyBranchType)
UPDATE Policies SET MilitaryProductionModifier = 4 WHERE PolicyBranchType = 'POLICY_BRANCH_HONOR';

-- Opener
INSERT INTO Policy_YieldFromUnitProduction
	(PolicyType, YieldType, Yield)
VALUES
	('POLICY_HONOR', 'YIELD_CULTURE', 10),
	('POLICY_HONOR', 'YIELD_FOOD', 10);

-- Imperium: strategic resource yields moved from Dominance
UPDATE Policy_ResourceYieldChanges SET PolicyType = 'POLICY_DISCIPLINE' WHERE PolicyType = 'POLICY_MILITARY_CASTE';

-- Administration (was Tribute) and finisher: no more culture from City-State tribute
DELETE FROM Policy_YieldFromMinorDemand WHERE PolicyType IN ('POLICY_WARRIOR_CODE', 'POLICY_HONOR_FINISHER');

INSERT INTO Policy_BuildingClassYieldChanges
	(PolicyType, BuildingClassType, YieldType, YieldChange)
VALUES
	('POLICY_WARRIOR_CODE', 'BUILDINGCLASS_BARRACKS', 'YIELD_SCIENCE', 1),
	('POLICY_WARRIOR_CODE', 'BUILDINGCLASS_ARMORY', 'YIELD_SCIENCE', 1),
	('POLICY_WARRIOR_CODE', 'BUILDINGCLASS_MILITARY_ACADEMY', 'YIELD_SCIENCE', 1),
	('POLICY_MILITARY_TRADITION', 'BUILDINGCLASS_WALLS', 'YIELD_FOOD', 2),
	('POLICY_MILITARY_TRADITION', 'BUILDINGCLASS_CASTLE', 'YIELD_FOOD', 2),
	('POLICY_MILITARY_TRADITION', 'BUILDINGCLASS_BASTION_FORT', 'YIELD_FOOD', 2);

INSERT INTO Policy_BuildingClassProductionModifiers
	(PolicyType, BuildingClassType, ProductionModifier)
VALUES
	('POLICY_WARRIOR_CODE', 'BUILDINGCLASS_BARRACKS', 25),
	('POLICY_WARRIOR_CODE', 'BUILDINGCLASS_ARMORY', 25),
	('POLICY_WARRIOR_CODE', 'BUILDINGCLASS_MILITARY_ACADEMY', 25);

-- Militarism: garrisons replace the city strength condition for culture and happiness, maintenance moves to Dominance
UPDATE Policies
SET
	CulturePerGarrisonedUnit = 3,
	HappinessPerGarrisonedUnit = 1,
	HappinessPerCityOverStrengthThreshold = 0,
	UnitGoldMaintenanceMod = 0,
	RouteGoldMaintenanceMod = 0
WHERE Type = 'POLICY_MILITARY_TRADITION';

DELETE FROM Policy_YieldPerCityOverStrengthThreshold
WHERE PolicyType = 'POLICY_MILITARY_TRADITION' AND YieldType = 'YIELD_CULTURE';

-- Dominance
UPDATE Policies
SET UnitGoldMaintenanceMod = -15, RouteGoldMaintenanceMod = -50
WHERE Type = 'POLICY_MILITARY_CASTE';

-- Finisher
UPDATE Policies SET StrategicResourceMod = 25 WHERE Type = 'POLICY_HONOR_FINISHER';

-- ============================================================
-- Texts
-- ============================================================
-- REPLACE and not a full rewrite: More Wonders and Bare Necessities patch the same text
UPDATE Language_en_US
SET Text = REPLACE(Text, '[NEWLINE][ICON_BULLET]+25% combat bonus VS Barbarians', '[NEWLINE][ICON_BULLET]When a City trains a Military Unit, gain [ICON_CULTURE] Culture and [ICON_FOOD] Food in that City, each equal to 10% of its [ICON_PRODUCTION] Production cost.[NEWLINE][ICON_BULLET]+25% combat bonus VS Barbarians')
WHERE Tag = 'TXT_KEY_POLICY_BRANCH_HONOR_HELP';

UPDATE Language_en_US
SET Text = REPLACE(Text, 'Each Authority policy unlocked grants:[ENDCOLOR]', 'Each Authority policy unlocked grants:[ENDCOLOR][NEWLINE][ICON_BULLET]+4% [ICON_PRODUCTION] Production when training Military Units.')
WHERE Tag = 'TXT_KEY_POLICY_BRANCH_HONOR_HELP';

UPDATE Language_en_US
SET Text = REPLACE(Text, 'Adopting all policies in Authority grants:[ENDCOLOR]', 'Adopting all policies in Authority grants:[ENDCOLOR][NEWLINE][ICON_BULLET]+25% quantity of Strategic Resources.')
WHERE Tag = 'TXT_KEY_POLICY_BRANCH_HONOR_HELP';

UPDATE Language_en_US
SET Text = REPLACE(Text, 'conquer Cities, scaling with Era.', 'conquer Cities, scaling with Era.[NEWLINE][ICON_BULLET]+1 [ICON_PRODUCTION] Production and +2 [ICON_CULTURE_LOCAL] Border Growth Points from Strategic Resources.')
WHERE Tag = 'TXT_KEY_POLICY_DISCIPLINE_HELP';

UPDATE Language_en_US
SET Text = 'Administration'
WHERE Tag = 'TXT_KEY_POLICY_WARRIOR_CODE';

UPDATE Language_en_US
SET Text = '[COLOR_POSITIVE_TEXT]Administration[ENDCOLOR][NEWLINE][ICON_BULLET]A [COLOR_POSITIVE_TEXT]Settler[ENDCOLOR] appears near the [ICON_CAPITAL] Capital.[NEWLINE][ICON_BULLET]+1 [ICON_RESEARCH] Science from Barracks, Armories, and Military Academies.[NEWLINE][ICON_BULLET]+25% [ICON_PRODUCTION] Production when constructing Barracks, Armories, and Military Academies.'
WHERE Tag = 'TXT_KEY_POLICY_WARRIOR_CODE_HELP';

UPDATE Language_en_US
SET Text = 'Administration is the organization and management of public affairs. Large states depended on officials, records, and permanent military institutions to govern new territory, raise revenue, and keep their armies supplied.'
WHERE Tag = 'TXT_KEY_POLICY_WARRIORCODE_TEXT';

UPDATE Language_en_US
SET Text = '[COLOR_POSITIVE_TEXT]Militarism[ENDCOLOR][NEWLINE][ICON_BULLET]+1 [ICON_HAPPINESS_1] Happiness and +3 [ICON_CULTURE] Culture for each Garrison.[NEWLINE][ICON_BULLET]+2 [ICON_PRODUCTION] Production in Cities with at least 10 [ICON_STRENGTH] Strength.[NEWLINE][ICON_BULLET]+2 [ICON_FOOD] Food from Walls, Castles, and Bastion Forts.'
WHERE Tag = 'TXT_KEY_POLICY_MILITARY_TRADITION_HELP';

UPDATE Language_en_US
SET Text = '[COLOR_POSITIVE_TEXT]Dominance[ENDCOLOR][NEWLINE][ICON_BULLET]All Melee Units gain the [COLOR_POSITIVE_TEXT]{TXT_KEY_PROMOTION_ENDURANCE}[ENDCOLOR] Promotion (Heal 15 HP after defeating an Enemy Unit).[NEWLINE][ICON_BULLET]+5 [ICON_SILVER_FIST] Military Supply.[NEWLINE][ICON_BULLET]-15% [ICON_GOLD] Unit Maintenance.[NEWLINE][ICON_BULLET]-50% [ICON_GOLD] Route Maintenance.'
WHERE Tag = 'TXT_KEY_POLICY_MILITARY_CASTE_HELP';
