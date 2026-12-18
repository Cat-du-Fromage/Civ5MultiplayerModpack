/*

	Ethnic Diversity
	Mod Compatibility file
	by Nutty (2016)

	Adjust size, formation, number of figures for various mods

*/
--UPDATE ArtDefine_UnitMemberInfos SET Scale = ? WHERE Type = '';
--UPDATE ArtDefine_UnitInfoMemberInfos SET NumMembers = ? WHERE UnitMemberInfoType = '';
--UPDATE ArtDefine_UnitMemberInfos SET Model = '' WHERE Type = '';
--UPDATE ArtDefine_UnitInfos SET Formation = '' WHERE Type = '';

UPDATE ArtDefine_UnitMemberInfos SET Model = 'battle_galley.fxsxml' WHERE Type = 'ART_DEF_UNIT_MEMBER_U_BYZANTIUM_DROMON';
UPDATE ArtDefine_UnitMemberInfos SET Scale = 0.09 WHERE Type = 'ART_DEF_UNIT_MEMBER_U_BYZANTIUM_DROMON';

UPDATE ArtDefine_UnitMemberInfos SET Model = 'gurkha.fxsxml' WHERE Type = 'ART_DEF_UNIT_MERC_GUERILLA';
UPDATE ArtDefine_UnitMemberInfos SET Scale = 0.12 WHERE Type = 'ART_DEF_UNIT_MERC_GUERILLA';

UPDATE ArtDefine_UnitMemberInfos SET Model = 'mod_spanish_galleon.fxsxml' WHERE Type = 'ART_DEF_UNIT_MEMBER_SPAIN_ARMADA';
UPDATE ArtDefine_UnitMemberInfos SET Scale = 0.18 WHERE Type = 'ART_DEF_UNIT_MEMBER_SPAIN_ARMADA';

-- ============================================================================
-- Enlightenment Era / Vox Populi Explorer compatibility
-- ============================================================================
-- Current Enlightenment Era uses UNIT_EE_ADVENTURER for the gameplay unit,
-- while its model intentionally retains the legacy ArtDefine name
-- ART_DEF_UNIT_EE_EXPLORER.
--
-- These UPDATEs are harmless when the corresponding unit does not exist.
-- The EXISTS checks prevent assigning an ArtDefine that is absent from the DB.

UPDATE Units
SET UnitArtInfo = 'ART_DEF_UNIT_EE_EXPLORER'
WHERE Type = 'UNIT_EE_ADVENTURER'
  AND EXISTS (
      SELECT 1
      FROM ArtDefine_UnitInfos
      WHERE Type = 'ART_DEF_UNIT_EE_EXPLORER'
  );

-- ============================================================================
-- Vox Populi 5.5.1 Explorer compatibility
-- ============================================================================
-- The Explorer in VP 5.5.1 is ART_DEF_UNIT_VP_EXPLORER. Its Bandeirante
-- members are *_1, *_2 and *_3, not the obsolete unsuffixed member.
-- Preserve a legacy alias for addons that still request EXPLORER_CBP.
INSERT OR REPLACE INTO ArtDefine_UnitInfos
    (Type, DamageStates, Formation, UnitFlagAtlas, UnitFlagIconOffset, IconAtlas, PortraitIndex)
SELECT 'ART_DEF_UNIT_EXPLORER_CBP', DamageStates, Formation, UnitFlagAtlas,
       UnitFlagIconOffset, IconAtlas, PortraitIndex
FROM ArtDefine_UnitInfos WHERE Type = 'ART_DEF_UNIT_VP_EXPLORER';

INSERT OR REPLACE INTO ArtDefine_StrategicView (StrategicViewType, TileType, Asset)
SELECT 'ART_DEF_UNIT_EXPLORER_CBP', TileType, Asset
FROM ArtDefine_StrategicView WHERE StrategicViewType = 'ART_DEF_UNIT_VP_EXPLORER';

DELETE FROM ArtDefine_UnitInfoMemberInfos
WHERE UnitInfoType = 'ART_DEF_UNIT_EXPLORER_CBP'
  AND EXISTS (SELECT 1 FROM ArtDefine_UnitInfoMemberInfos
              WHERE UnitInfoType = 'ART_DEF_UNIT_VP_EXPLORER');
INSERT INTO ArtDefine_UnitInfoMemberInfos (UnitInfoType, UnitMemberInfoType, NumMembers)
SELECT 'ART_DEF_UNIT_EXPLORER_CBP', a.UnitMemberInfoType, SUM(a.NumMembers)
FROM ArtDefine_UnitInfoMemberInfos AS a
JOIN ArtDefine_UnitMemberInfos AS m ON m.Type = a.UnitMemberInfoType
WHERE a.UnitInfoType = 'ART_DEF_UNIT_VP_EXPLORER'
GROUP BY a.UnitMemberInfoType;

-- Use the genuine VP art, keeping its up-to-date figures, formations and icons.
UPDATE Units SET UnitArtInfo = 'ART_DEF_UNIT_VP_EXPLORER'
WHERE Type = 'UNIT_EXPLORER'
  AND EXISTS (SELECT 1 FROM ArtDefine_UnitInfos
              WHERE Type = 'ART_DEF_UNIT_VP_EXPLORER')
  AND EXISTS (SELECT 1 FROM ArtDefine_UnitInfoMemberInfos
              WHERE UnitInfoType = 'ART_DEF_UNIT_VP_EXPLORER');
