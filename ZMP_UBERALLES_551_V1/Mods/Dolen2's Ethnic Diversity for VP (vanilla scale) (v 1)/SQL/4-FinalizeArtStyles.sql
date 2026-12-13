/*

	Ethnic Diversity (based on R.E.D. Modpack)
	ArtStyle final table configuration
	by Nutty and Gedemon (2016)

	This file sets the final (non-fallback) artstyle suffix by civilization (ethnic units will refer to that artstyle), 
	based on entries in 1-ArtStyleConfig.sql

*/

-- Finalize unit styles
UPDATE Civilizations
SET ArtStyleSuffix = (SELECT AC_Suffix FROM EDArtStyleConfiguration WHERE AC_CS = 0 AND AC_Suffix <> '' AND 'CIVILIZATION_' || AC_Civ = Civilizations.Type LIMIT 1)
WHERE EXISTS (SELECT 1 FROM EDArtStyleConfiguration WHERE AC_CS = 0 AND AC_Suffix <> '' AND 'CIVILIZATION_' || AC_Civ = Civilizations.Type);
UPDATE MinorCivilizations
SET ArtStyleSuffix = (SELECT AC_Suffix FROM EDArtStyleConfiguration WHERE AC_CS = 1 AND AC_Suffix <> '' AND 'MINOR_CIV_' || AC_Civ = MinorCivilizations.Type LIMIT 1)
WHERE EXISTS (SELECT 1 FROM EDArtStyleConfiguration WHERE AC_CS = 1 AND AC_Suffix <> '' AND 'MINOR_CIV_' || AC_Civ = MinorCivilizations.Type);



-------------------------------------------------
-- Delete temporary EDArtStyleConfiguration table
-------------------------------------------------
--DROP TABLE EDArtStyleConfiguration;