SET SEARCH_PATH TO IPL;

SELECT 
    p.PlayerID,
    p."Name",
    p.Nationality,
    p."Role",
    ypd.TotalRuns,
    ypd.TotalWickets,
    ypd."Year"
FROM Players p
INNER JOIN YearwisePlayerDetails ypd ON p.PlayerID = ypd.PlayerID
WHERE p.Nationality = 'India' 
  AND ypd."Year" = 2022
ORDER BY ypd.TotalRuns DESC;

SELECT 
    p.PlayerID,
    p."Name",
    ypd.TotalRuns,
    ypd."Year",
    ypd.TeamID
FROM YearwisePlayerDetails ypd
INNER JOIN Players p ON ypd.PlayerID = p.PlayerID
WHERE ypd."Year" = 2022
ORDER BY ypd.TotalRuns DESC
LIMIT 10;

SELECT 
    p.PlayerID,
    p."Name",
    ypd.TotalWickets,
    ypd."Year",
    ypd.TeamID,
    p.BowlingStyle
FROM YearwisePlayerDetails ypd
INNER JOIN Players p ON ypd.PlayerID = p.PlayerID
WHERE ypd."Year" = 2022 
  AND ypd.TotalWickets IS NOT NULL
ORDER BY ypd.TotalWickets DESC
LIMIT 10;

SELECT 
    ypd."Year",
    ypd.TotalRuns,
    ypd.TotalWickets,
    ypd.TeamID,
    p."Name"
FROM YearwisePlayerDetails ypd
INNER JOIN Players p ON ypd.PlayerID = p.PlayerID
WHERE ypd.PlayerID = '00012'
ORDER BY ypd."Year" DESC;

SELECT 
    p.PlayerID,
    p."Name",
    p."Role",
    ypd.TotalRuns,
    ypd.TotalWickets,
    ypd.PlayerPrice
FROM YearwisePlayerDetails ypd
INNER JOIN Players p ON ypd.PlayerID = p.PlayerID
WHERE ypd.TeamID = 'RCB' 
  AND ypd."Year" = 2022
ORDER BY ypd.PlayerPrice DESC;

SELECT 
    m.MatchID,
    m.MatchType,
    m."Date",
    m.StadiumName,
    m.City,
    pl."Name" as ManOfTheMatch
FROM "Match" m
LEFT JOIN Players pl ON m.ManOfTheMatch = pl.PlayerID
WHERE m.City = 'Mumbai'
  AND m."Date" BETWEEN '2020-01-01' AND '2022-12-31'
ORDER BY m."Date" DESC;

SELECT 
    p.MatchID,
    p.TeamID,
    p.TeamRuns,
    p.Winner,
    m."Date",
    m.StadiumName
FROM Played p
INNER JOIN "Match" m ON p.MatchID = m.MatchID
WHERE p.TeamID IN ('RCB', 'CSK', 'MI')
  AND m."Date" BETWEEN '2020-01-01' AND '2022-12-31'
  AND p.Winner = '1'
ORDER BY m."Date" DESC;

SELECT 
    p.PlayerID,
    p."Name",
    p.StrikeRate,
    p.Nationality,
    p.BattingStyle
FROM Players p
WHERE p.StrikeRate > 130
  AND p."Role" IN ('Batsman', 'All-rounder')
ORDER BY p.StrikeRate DESC;

SELECT 
    h.CoachID,
    h.CoachName,
    h.Country,
    td.TeamID,
    td."Year",
    t.TeamName
FROM TeamDetails td
INNER JOIN HeadCoach h ON td.CoachID = h.CoachID
INNER JOIN Teams t ON td.TeamID = t.TeamID
WHERE h.Country = 'India'
ORDER BY td."Year" DESC, t.TeamName;

SELECT 
    td.TeamID,
    t.TeamName,
    td."Year",
    td.SponsorCompany,
    ts.BusinessDomain,
    td.SponsorAmount
FROM TeamDetails td
INNER JOIN Teams t ON td.TeamID = t.TeamID
INNER JOIN TitleSponsor ts ON td.SponsorCompany = ts.CompanyName
WHERE td."Year" >= 2020
ORDER BY td.SponsorAmount DESC;

SELECT 
    m.StadiumName,
    m.City,
    s.Capacity,
    COUNT(m.MatchID) as MatchCount,
    SUM(CAST(p.TeamRuns AS INTEGER)) as TotalRuns
FROM "Match" m
LEFT JOIN Stadium s ON m.StadiumName = s.StadiumName AND m.City = s.City
LEFT JOIN Played p ON m.MatchID = p.MatchID
WHERE m."Date" >= '2020-01-01'
GROUP BY m.StadiumName, m.City, s.Capacity
ORDER BY MatchCount DESC;

SELECT 
    m.MatchID,
    m."Date",
    t1.TeamName as Team1,
    p1.TeamRuns as Team1Runs,
    t2.TeamName as Team2,
    p2.TeamRuns as Team2Runs,
    CASE WHEN p1.Winner = '1' THEN t1.TeamName ELSE t2.TeamName END as Winner,
    pl."Name" as ManOfTheMatch
FROM "Match" m
INNER JOIN Played p1 ON m.MatchID = p1.MatchID AND p1.Winner = '1'
INNER JOIN Played p2 ON m.MatchID = p2.MatchID AND p2.Winner = '0'
INNER JOIN Teams t1 ON p1.TeamID = t1.TeamID
INNER JOIN Teams t2 ON p2.TeamID = t2.TeamID
LEFT JOIN Players pl ON m.ManOfTheMatch = pl.PlayerID
WHERE m."Date" BETWEEN '2020-01-01' AND '2022-12-31'
ORDER BY m."Date" DESC;

SELECT 
    i."Year",
    i.ChampionTeam,
    t.TeamName,
    i.TitleSponsor,
    pl."Name" as ManOfTheSeries,
    COUNT(DISTINCT m.MatchID) as TotalMatches
FROM IPL i
INNER JOIN Teams t ON i.ChampionTeam = t.TeamID
LEFT JOIN Players pl ON i.ManOfTheSeries = pl.PlayerID
LEFT JOIN "Match" m ON EXTRACT(YEAR FROM m."Date") = i."Year"
WHERE i."Year" BETWEEN 2015 AND 2022
GROUP BY i."Year", i.ChampionTeam, t.TeamName, i.TitleSponsor, pl."Name"
ORDER BY i."Year" DESC;

SELECT 
    up.UmpireID,
    u."Name",
    u.Country,
    COUNT(up.MatchID) as MatchesUmpired,
    COUNT(DISTINCT EXTRACT(YEAR FROM m."Date")) as SeasonsCovered
FROM UmpiredBy up
INNER JOIN Umpire u ON up.UmpireID = u.UmpireID
INNER JOIN "Match" m ON up.MatchID = m.MatchID
WHERE m."Date" >= '2020-01-01'
GROUP BY up.UmpireID, u."Name", u.Country
ORDER BY MatchesUmpired DESC;

SELECT 
    p.PlayerID,
    p."Name",
    p.Nationality,
    AVG(ypd.PlayerPrice) as AvgPrice,
    MAX(ypd.PlayerPrice) as MaxPrice,
    MIN(ypd.PlayerPrice) as MinPrice,
    COUNT(DISTINCT ypd."Year") as SeasonCount
FROM YearwisePlayerDetails ypd
INNER JOIN Players p ON ypd.PlayerID = p.PlayerID
WHERE ypd."Year" >= 2020
GROUP BY p.PlayerID, p."Name", p.Nationality
HAVING COUNT(DISTINCT ypd."Year") >= 2
ORDER BY AvgPrice DESC;

SELECT 
    indexname,
    idx_scan,
    idx_tup_read,
    idx_tup_fetch,
    pg_size_pretty(pg_relation_size(indexrelid)) as size
FROM pg_stat_user_indexes
WHERE schemaname = 'ipl'
ORDER BY idx_scan DESC;

SELECT 
    indexname,
    idx_scan,
    pg_size_pretty(pg_relation_size(indexrelid)) as size
FROM pg_stat_user_indexes
WHERE schemaname = 'ipl' 
  AND idx_scan = 0
ORDER BY pg_relation_size(indexrelid) DESC;

SELECT 
    tablename,
    pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) as total_size,
    pg_size_pretty(pg_relation_size(schemaname||'.'||tablename)) as table_size
FROM pg_tables
WHERE schemaname = 'ipl'
ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC;