SET SEARCH_PATH TO IPL;

CREATE INDEX idx_ypd_year 
ON YearwisePlayerDetails("Year")
WHERE "Year" IS NOT NULL;

CREATE INDEX idx_ypd_player_year 
ON YearwisePlayerDetails(PlayerID, "Year");

CREATE INDEX idx_ypd_team_year 
ON YearwisePlayerDetails(TeamID, "Year");

CREATE INDEX idx_td_year 
ON TeamDetails("Year");

CREATE INDEX idx_td_team 
ON TeamDetails(TeamID);

CREATE INDEX idx_match_date 
ON "Match"("Date")
WHERE "Date" IS NOT NULL;

CREATE INDEX idx_match_manofmatch 
ON "Match"(ManOfTheMatch);

CREATE INDEX idx_player_nationality 
ON Players(Nationality)
WHERE Nationality IS NOT NULL;

CREATE INDEX idx_player_role 
ON Players("Role")
WHERE "Role" IS NOT NULL;

CREATE INDEX idx_team_name 
ON Teams(TeamName);

CREATE INDEX idx_coach_country 
ON HeadCoach(Country)
WHERE Country IS NOT NULL;

CREATE INDEX idx_umpire_country 
ON Umpire(Country)
WHERE Country IS NOT NULL;

CREATE INDEX idx_stadium_city 
ON Stadium(City)
WHERE City IS NOT NULL;

CREATE INDEX idx_stadium_capacity 
ON Stadium(Capacity);

CREATE INDEX idx_played_winner 
ON Played(Winner)
WHERE Winner IS NOT NULL;

CREATE INDEX idx_played_team 
ON Played(TeamID);

CREATE INDEX idx_td_sponsor 
ON TeamDetails(SponsorCompany);

CREATE INDEX idx_player_strikerate_desc 
ON Players(StrikeRate DESC NULLS LAST)
WHERE StrikeRate IS NOT NULL;

CREATE INDEX idx_ypd_totalruns_desc 
ON YearwisePlayerDetails(TotalRuns DESC NULLS LAST)
WHERE TotalRuns IS NOT NULL;

CREATE INDEX idx_ypd_totalwickets_desc 
ON YearwisePlayerDetails(TotalWickets DESC NULLS LAST)
WHERE TotalWickets IS NOT NULL;

CREATE INDEX idx_player_name 
ON Players("Name");

CREATE INDEX idx_team_owner 
ON Teams(OwnerCompany);

CREATE INDEX idx_player_comprehensive 
ON Players(PlayerID, "Name", Nationality, "Role")
WHERE "Role" IS NOT NULL;

CREATE INDEX idx_match_composite 
ON "Match"(City, "Date", MatchType)
WHERE "Date" IS NOT NULL;

CREATE INDEX idx_ypd_player_year_team 
ON YearwisePlayerDetails(PlayerID, "Year", TeamID);

CREATE INDEX idx_td_year_team_coach 
ON TeamDetails("Year", TeamID, CoachID);

CREATE INDEX idx_match_recent 
ON "Match"("Date", MatchID)
WHERE EXTRACT(YEAR FROM "Date") >= 2020;

CREATE INDEX idx_player_active 
ON Players(PlayerID, "Name", Nationality)
WHERE StrikeRate IS NOT NULL;

CREATE INDEX idx_bowler_specialization 
ON Players(PlayerID, "Name", Nationality)
WHERE "Role" = 'Bowler';

CREATE INDEX idx_batsman_specialization 
ON Players(PlayerID, "Name", Nationality)
WHERE "Role" = 'Batsman';

ANALYZE YearwisePlayerDetails;
ANALYZE "Match";
ANALYZE Players;
ANALYZE TeamDetails;
ANALYZE Teams;
ANALYZE Played;
ANALYZE Stadium;
ANALYZE HeadCoach;
ANALYZE Umpire;

SELECT 
    ix.tablename,
    ix.indexname,
    ix.indexdef,
    pg_size_pretty(
        pg_relation_size(format('%I.%I', ix.schemaname, ix.indexname)::regclass)
    ) as index_size
FROM pg_indexes ix
WHERE ix.schemaname = 'ipl'
ORDER BY ix.tablename, ix.indexname;

SELECT 
    'Index Storage Summary' as metric,
    pg_size_pretty(SUM(pg_relation_size(i.indexrelid))) as total_index_size
FROM pg_index i
JOIN pg_class c ON i.indexrelid = c.oid
WHERE c.relnamespace = (SELECT oid FROM pg_namespace WHERE nspname = 'ipl');

DO $$ 
BEGIN
    RAISE NOTICE 'INDEX CREATION COMPLETE';
    RAISE NOTICE 'TOTAL: 30 indexes created';
END $$;