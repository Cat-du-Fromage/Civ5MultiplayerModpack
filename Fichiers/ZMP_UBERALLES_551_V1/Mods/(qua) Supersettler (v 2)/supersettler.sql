-- Vox Populi 5.5.1: register a sound script for the temporary settler.
-- Copy its sounds from the normal Settler, so there is no new sound dependency.
INSERT OR IGNORE INTO UnitGameplay2DScripts
    (UnitType, FirstSelectionSound, SelectionSound)
SELECT 'UNIT_SUPERSETTLER', FirstSelectionSound, SelectionSound
FROM UnitGameplay2DScripts
WHERE UnitType = 'UNIT_SETTLER';

-- Convert only the newly inserted free unit, not all other civilizations.
CREATE TRIGGER SuperSettler
AFTER INSERT ON Civilization_FreeUnits
WHEN NEW.UnitClassType = 'UNITCLASS_SETTLER'
BEGIN
    UPDATE Civilization_FreeUnits
    SET UnitClassType = 'UNITCLASS_SUPERSETTLER'
    WHERE rowid = NEW.rowid;
END;
