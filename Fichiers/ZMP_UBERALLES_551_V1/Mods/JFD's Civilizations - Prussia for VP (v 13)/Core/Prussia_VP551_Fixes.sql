-- Prussia for Vox Populi 5.5.1: load-order-safe compatibility fixes.
-- Only references native VP tables and existing original-Prussia IDs.
-- Remap the outdated Enlightenment Era triggers: they watched for an unrelated
-- Galleon's Cost becoming exactly 400, which is not a guaranteed load signal.
DROP TRIGGER IF EXISTS JarPrussiaEECompatibility01;
DROP TRIGGER IF EXISTS JarPrussiaEECompatibility02;
DROP TRIGGER IF EXISTS JarPrussiaEECompatibility03;
DROP TRIGGER IF EXISTS JarPrussiaEECompatibility04;

-- The Cuirassier is a mounted ranged unit in VP 5.5.1.  Prussia's custom
-- implementation copied its combat class but silently lost IsMounted (DEFAULT 0).
-- These are attributes of the replacement UNIT, not the free promotion.
UPDATE Units
SET IsMounted = (SELECT IsMounted FROM Units WHERE Type = 'UNIT_CUIRASSIER'),
    ObsoleteTech = (SELECT ObsoleteTech FROM Units WHERE Type = 'UNIT_CUIRASSIER')
WHERE Type = 'UNIT_JFD_DEATHS_HEAD' AND EXISTS
    (SELECT 1 FROM Units WHERE Type = 'UNIT_CUIRASSIER');
UPDATE Units
SET ObsoleteTech = (SELECT ObsoleteTech FROM Units WHERE Type = 'UNIT_RIFLEMAN'),
    MoveRate = (SELECT MoveRate FROM Units WHERE Type = 'UNIT_RIFLEMAN')
WHERE Type = 'UNIT_JFD_LANDWEHR' AND EXISTS
    (SELECT 1 FROM Units WHERE Type = 'UNIT_RIFLEMAN');

-- The original code copied zero purchase prerequisites and tried to UPDATE
-- a row it never created.  Preserve the Cuirassier's actual requirements.
INSERT INTO Unit_BuildingClassPurchaseRequireds (UnitType, BuildingClassType)
SELECT 'UNIT_JFD_DEATHS_HEAD', b.BuildingClassType
FROM Unit_BuildingClassPurchaseRequireds AS b
WHERE b.UnitType = 'UNIT_CUIRASSIER'
AND NOT EXISTS (
    SELECT 1 FROM Unit_BuildingClassPurchaseRequireds AS p
    WHERE p.UnitType = 'UNIT_JFD_DEATHS_HEAD' AND p.BuildingClassType = b.BuildingClassType
);

-- Enlightenment Era may already have loaded (the immediate SQL below) OR
-- load afterwards (the INSERT / UPDATE triggers).  Unlike the old sentinel,
-- these synchronize directly with the relevant EE units and buildings.
UPDATE Buildings
SET Cost = (SELECT Cost FROM Buildings WHERE Type = 'BUILDING_EE_GUNSMITH'),
    PrereqTech = (SELECT PrereqTech FROM Buildings WHERE Type = 'BUILDING_EE_GUNSMITH'),
    GoldMaintenance = (SELECT MAX(0, GoldMaintenance - 1) FROM Buildings WHERE Type = 'BUILDING_EE_GUNSMITH')
WHERE Type = 'BUILDING_PRUSSIAN_KRIEGSSCHULE'
  AND EXISTS (SELECT 1 FROM Buildings WHERE Type = 'BUILDING_EE_GUNSMITH');

CREATE TRIGGER PrussiaVP551_GunsmithAdded AFTER INSERT ON Buildings
WHEN NEW.Type = 'BUILDING_EE_GUNSMITH'
BEGIN
    UPDATE Buildings SET Cost = NEW.Cost, PrereqTech = NEW.PrereqTech,
        GoldMaintenance = MAX(0, NEW.GoldMaintenance - 1)
    WHERE Type = 'BUILDING_PRUSSIAN_KRIEGSSCHULE';
END;
CREATE TRIGGER PrussiaVP551_GunsmithChanged
AFTER UPDATE OF Cost, PrereqTech, GoldMaintenance ON Buildings
WHEN NEW.Type = 'BUILDING_EE_GUNSMITH'
BEGIN
    UPDATE Buildings SET Cost = NEW.Cost, PrereqTech = NEW.PrereqTech,
        GoldMaintenance = MAX(0, NEW.GoldMaintenance - 1)
    WHERE Type = 'BUILDING_PRUSSIAN_KRIEGSSCHULE';
END;

-- No arbitrary +5/+3 bonus: use the same +2 melee / +1 ranged values as
-- the original explicit EE case, regardless of how EE was loaded.
UPDATE Units
SET Class = (SELECT Class FROM Units WHERE Type = 'UNIT_EE_DRAGOON'),
    Cost = (SELECT Cost FROM Units WHERE Type = 'UNIT_EE_DRAGOON'),
    FaithCost = (SELECT FaithCost FROM Units WHERE Type = 'UNIT_EE_DRAGOON'),
    Combat = (SELECT Combat + 2 FROM Units WHERE Type = 'UNIT_EE_DRAGOON'),
    RangedCombat = (SELECT RangedCombat + 1 FROM Units WHERE Type = 'UNIT_EE_DRAGOON'),
    PrereqTech = (SELECT PrereqTech FROM Units WHERE Type = 'UNIT_EE_DRAGOON'),
    ObsoleteTech = (SELECT ObsoleteTech FROM Units WHERE Type = 'UNIT_EE_DRAGOON'),
    IsMounted = (SELECT IsMounted FROM Units WHERE Type = 'UNIT_EE_DRAGOON')
WHERE Type = 'UNIT_JFD_DEATHS_HEAD'
  AND EXISTS (SELECT 1 FROM Units WHERE Type = 'UNIT_EE_DRAGOON');

UPDATE Civilization_UnitClassOverrides
SET UnitClassType = (SELECT Class FROM Units WHERE Type = 'UNIT_EE_DRAGOON')
WHERE CivilizationType = 'CIVILIZATION_JFD_PRUSSIA'
  AND UnitType = 'UNIT_JFD_DEATHS_HEAD'
  AND EXISTS (SELECT 1 FROM Units WHERE Type = 'UNIT_EE_DRAGOON');

UPDATE Unit_ClassUpgrades
SET UnitClassType = (SELECT UnitClassType FROM Unit_ClassUpgrades
                     WHERE UnitType = 'UNIT_EE_DRAGOON' LIMIT 1)
WHERE UnitType = 'UNIT_JFD_DEATHS_HEAD'
AND EXISTS (SELECT 1 FROM Unit_ClassUpgrades WHERE UnitType = 'UNIT_EE_DRAGOON');

CREATE TRIGGER PrussiaVP551_DragoonAdded AFTER INSERT ON Units
WHEN NEW.Type = 'UNIT_EE_DRAGOON'
BEGIN
    UPDATE Units SET Class = NEW.Class, Cost = NEW.Cost, FaithCost = NEW.FaithCost,
        Combat = NEW.Combat + 2, RangedCombat = NEW.RangedCombat + 1,
        PrereqTech = NEW.PrereqTech, ObsoleteTech = NEW.ObsoleteTech,
        IsMounted = NEW.IsMounted
    WHERE Type = 'UNIT_JFD_DEATHS_HEAD';
    UPDATE Civilization_UnitClassOverrides SET UnitClassType = NEW.Class
    WHERE CivilizationType = 'CIVILIZATION_JFD_PRUSSIA'
      AND UnitType = 'UNIT_JFD_DEATHS_HEAD';
END;
CREATE TRIGGER PrussiaVP551_DragoonChanged
AFTER UPDATE OF Class, Cost, FaithCost, Combat, RangedCombat, PrereqTech,
                ObsoleteTech, IsMounted ON Units
WHEN NEW.Type = 'UNIT_EE_DRAGOON'
BEGIN
    UPDATE Units SET Class = NEW.Class, Cost = NEW.Cost, FaithCost = NEW.FaithCost,
        Combat = NEW.Combat + 2, RangedCombat = NEW.RangedCombat + 1,
        PrereqTech = NEW.PrereqTech, ObsoleteTech = NEW.ObsoleteTech,
        IsMounted = NEW.IsMounted
    WHERE Type = 'UNIT_JFD_DEATHS_HEAD';
    UPDATE Civilization_UnitClassOverrides SET UnitClassType = NEW.Class
    WHERE CivilizationType = 'CIVILIZATION_JFD_PRUSSIA'
      AND UnitType = 'UNIT_JFD_DEATHS_HEAD';
END;

CREATE TRIGGER PrussiaVP551_DragoonUpgradeAdded AFTER INSERT ON Unit_ClassUpgrades
WHEN NEW.UnitType = 'UNIT_EE_DRAGOON'
BEGIN
    UPDATE Unit_ClassUpgrades SET UnitClassType = NEW.UnitClassType
    WHERE UnitType = 'UNIT_JFD_DEATHS_HEAD';
END;
CREATE TRIGGER PrussiaVP551_DragoonUpgradeChanged
AFTER UPDATE OF UnitClassType ON Unit_ClassUpgrades
WHEN NEW.UnitType = 'UNIT_EE_DRAGOON'
BEGIN
    UPDATE Unit_ClassUpgrades SET UnitClassType = NEW.UnitClassType
    WHERE UnitType = 'UNIT_JFD_DEATHS_HEAD';
END;

-- If EE's prerequisite rows exist, replace the original Cuirassier's with
-- the Dragoon's; the trigger catches EE loaded later.
DELETE FROM Unit_BuildingClassPurchaseRequireds
WHERE UnitType = 'UNIT_JFD_DEATHS_HEAD'
AND EXISTS (SELECT 1 FROM Unit_BuildingClassPurchaseRequireds WHERE UnitType = 'UNIT_EE_DRAGOON');
INSERT INTO Unit_BuildingClassPurchaseRequireds (UnitType, BuildingClassType)
SELECT 'UNIT_JFD_DEATHS_HEAD', b.BuildingClassType
FROM Unit_BuildingClassPurchaseRequireds AS b
WHERE b.UnitType = 'UNIT_EE_DRAGOON'
AND NOT EXISTS (SELECT 1 FROM Unit_BuildingClassPurchaseRequireds p
                WHERE p.UnitType = 'UNIT_JFD_DEATHS_HEAD'
                  AND p.BuildingClassType = b.BuildingClassType);

CREATE TRIGGER PrussiaVP551_DragoonPurchaseAdded
AFTER INSERT ON Unit_BuildingClassPurchaseRequireds
WHEN NEW.UnitType = 'UNIT_EE_DRAGOON'
BEGIN
    DELETE FROM Unit_BuildingClassPurchaseRequireds
    WHERE UnitType = 'UNIT_JFD_DEATHS_HEAD';
    INSERT INTO Unit_BuildingClassPurchaseRequireds(UnitType, BuildingClassType)
    SELECT 'UNIT_JFD_DEATHS_HEAD', BuildingClassType
    FROM Unit_BuildingClassPurchaseRequireds WHERE UnitType = 'UNIT_EE_DRAGOON';
END;

-- Correct an orphan civilization encyclopedia reference: the leader's long
-- history is already in this existing localized key, while the original
-- Leader.Civilopedia value refers to an undefined TXT_KEY_*.
UPDATE Leaders SET Civilopedia = 'TXT_KEY_CIVILOPEDIA_LEADERS_JFD_FREDERICK_TEXT_1'
WHERE Type = 'LEADER_JFD_FREDERICK';

-- The extra unit class has no units assigned (the Hussar belongs to
-- UNITCLASS_CUIRASSIER or the EE Dragoon class).  A second DefaultUnit for
-- the same unit could make unmodified civ unit-class lookups inconsistent.
DELETE FROM UnitClasses WHERE Type = 'UNITCLASS_DEATHS_HEAD'
AND NOT EXISTS (SELECT 1 FROM Units WHERE Class = 'UNITCLASS_DEATHS_HEAD');

-- Landwehr: same anti-air defense as the Rifleman it replaces.
UPDATE Units SET BaseLandAirDefense = (SELECT BaseLandAirDefense FROM Units WHERE Type = 'UNIT_RIFLEMAN')
WHERE Type = 'UNIT_JFD_LANDWEHR';

-- Staatseisenbahn: same Factory bonus as the VP 5.5.1 Coaling Station it replaces. No Coal needed, on purpose.
INSERT INTO Building_BuildingClassYieldChanges (BuildingType, BuildingClassType, YieldType, YieldChange)
SELECT 'BUILDING_STAATSEISENBAHN', BuildingClassType, YieldType, YieldChange
FROM Building_BuildingClassYieldChanges WHERE BuildingType = 'BUILDING_COALING_STATION';

-- "Army with a State": VP 5.5.1 removed the population-based Military Supply of Walls, Castle, Arsenal and Military Base (4 x 5%).
-- Prussia gets it back: 10% from the Unique Ability, 10% in Cities with a Kriegsschule.
UPDATE Traits SET ExtraSupplyPerPopulation = 10 WHERE Type = 'TRAIT_JFD_PRUSSIA';
UPDATE Buildings SET CitySupplyModifier = 10 WHERE Type = 'BUILDING_PRUSSIAN_KRIEGSSCHULE';
