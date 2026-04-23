SET SEARCH_PATH TO IPL;

CREATE TABLE IF NOT EXISTS benchmark_query_log (
    log_id BIGSERIAL PRIMARY KEY,
    benchmark_tag TEXT NOT NULL,
    query_id INT NOT NULL,
    query_name TEXT NOT NULL,
    run_type TEXT NOT NULL CHECK (run_type IN ('warmup', 'measured')),
    run_no INT NOT NULL,
    planning_time_ms NUMERIC(12,3),
    execution_time_ms NUMERIC(12,3),
    total_time_ms NUMERIC(12,3),
    rows_returned BIGINT,
    top_node_type TEXT,
    shared_hit_blocks BIGINT,
    shared_read_blocks BIGINT,
    benchmark_started_at TIMESTAMPTZ NOT NULL,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_benchmark_query_log_tag
ON benchmark_query_log(benchmark_tag, query_id, run_type, run_no);

DO $bench$
DECLARE
    v_benchmark_tag TEXT := 'after_indexes_2026_04_23';
    v_warmup_runs INT := 1;
    v_measured_runs INT := 5;
    v_clear_existing_tag BOOLEAN := TRUE;

    v_started_at TIMESTAMPTZ := clock_timestamp();
    v_plan JSONB;
    v_explain_sql TEXT;
    v_total_runs INT;
    q RECORD;
    i INT;
BEGIN
    IF v_warmup_runs < 0 OR v_measured_runs < 1 THEN
        RAISE EXCEPTION 'Invalid run configuration: warmup=% measured=%', v_warmup_runs, v_measured_runs;
    END IF;

    IF v_clear_existing_tag THEN
        DELETE FROM benchmark_query_log WHERE benchmark_tag = v_benchmark_tag;
    END IF;

    CREATE TEMP TABLE benchmark_queries (
        query_id INT PRIMARY KEY,
        query_name TEXT NOT NULL,
        query_sql TEXT NOT NULL
    ) ON COMMIT DROP;

    INSERT INTO benchmark_queries(query_id, query_name, query_sql)
    VALUES
    (1, 'Players by country and season', $q1$
        SELECT p.PlayerID, p."Name", p.Nationality, p."Role", ypd.TotalRuns, ypd.TotalWickets, ypd."Year"
        FROM Players p
        INNER JOIN YearwisePlayerDetails ypd ON p.PlayerID = ypd.PlayerID
        WHERE p.Nationality = 'India' AND ypd."Year" = 2022
        ORDER BY ypd.TotalRuns DESC
    $q1$),

    (2, 'Top 10 run scorers in season', $q2$
        SELECT p.PlayerID, p."Name", ypd.TotalRuns, ypd."Year", ypd.TeamID
        FROM YearwisePlayerDetails ypd
        INNER JOIN Players p ON ypd.PlayerID = p.PlayerID
        WHERE ypd."Year" = 2022
        ORDER BY ypd.TotalRuns DESC
        LIMIT 10
    $q2$),

    (3, 'Top 10 wicket takers in season', $q3$
        SELECT p.PlayerID, p."Name", ypd.TotalWickets, ypd."Year", ypd.TeamID, p.BowlingStyle
        FROM YearwisePlayerDetails ypd
        INNER JOIN Players p ON ypd.PlayerID = p.PlayerID
        WHERE ypd."Year" = 2022 AND ypd.TotalWickets IS NOT NULL
        ORDER BY ypd.TotalWickets DESC
        LIMIT 10
    $q3$),

    (4, 'Player performance across seasons', $q4$
        SELECT ypd."Year", ypd.TotalRuns, ypd.TotalWickets, ypd.TeamID, p."Name"
        FROM YearwisePlayerDetails ypd
        INNER JOIN Players p ON ypd.PlayerID = p.PlayerID
        WHERE ypd.PlayerID = '00012'
        ORDER BY ypd."Year" DESC
    $q4$),

    (5, 'Players in specific team-season', $q5$
        SELECT p.PlayerID, p."Name", p."Role", ypd.TotalRuns, ypd.TotalWickets, ypd.PlayerPrice
        FROM YearwisePlayerDetails ypd
        INNER JOIN Players p ON ypd.PlayerID = p.PlayerID
        WHERE ypd.TeamID = 'RCB' AND ypd."Year" = 2022
        ORDER BY ypd.PlayerPrice DESC
    $q5$),

    (6, 'Matches by venue and date range', $q6$
        SELECT m.MatchID, m.MatchType, m."Date", m.StadiumName, m.City, pl."Name" as ManOfTheMatch
        FROM "Match" m
        LEFT JOIN Players pl ON m.ManOfTheMatch = pl.PlayerID
        WHERE m.City = 'Mumbai' AND m."Date" BETWEEN '2020-01-01' AND '2022-12-31'
        ORDER BY m."Date" DESC
    $q6$),

    (7, 'Winning matches for selected teams', $q7$
        SELECT p.MatchID, p.TeamID, p.TeamRuns, p.Winner, m."Date", m.StadiumName
        FROM Played p
        INNER JOIN "Match" m ON p.MatchID = m.MatchID
        WHERE p.TeamID IN ('RCB', 'CSK', 'MI')
          AND m."Date" BETWEEN '2020-01-01' AND '2022-12-31'
          AND p.Winner = '1'
        ORDER BY m."Date" DESC
    $q7$),

    (8, 'Aggressive batsmen', $q8$
        SELECT p.PlayerID, p."Name", p.StrikeRate, p.Nationality, p.BattingStyle
        FROM Players p
        WHERE p.StrikeRate > 130
          AND p."Role" IN ('Batsman', 'All-rounder')
        ORDER BY p.StrikeRate DESC
    $q8$),

    (9, 'Coaches and team history', $q9$
        SELECT h.CoachID, h.CoachName, h.Country, td.TeamID, td."Year", t.TeamName
        FROM TeamDetails td
        INNER JOIN HeadCoach h ON td.CoachID = h.CoachID
        INNER JOIN Teams t ON td.TeamID = t.TeamID
        WHERE h.Country = 'India'
        ORDER BY td."Year" DESC, t.TeamName
    $q9$),

    (10, 'Team sponsorship details', $q10$
        SELECT td.TeamID, t.TeamName, td."Year", td.SponsorCompany, ts.BusinessDomain, td.SponsorAmount
        FROM TeamDetails td
        INNER JOIN Teams t ON td.TeamID = t.TeamID
        INNER JOIN TitleSponsor ts ON td.SponsorCompany = ts.CompanyName
        WHERE td."Year" >= 2020
        ORDER BY td.SponsorAmount DESC
    $q10$),

    (11, 'Stadium utilization analysis', $q11$
        SELECT m.StadiumName, m.City, s.Capacity,
               COUNT(m.MatchID) as MatchCount,
               SUM(CAST(p.TeamRuns AS INTEGER)) as TotalRuns
        FROM "Match" m
        LEFT JOIN Stadium s ON m.StadiumName = s.StadiumName AND m.City = s.City
        LEFT JOIN Played p ON m.MatchID = p.MatchID
        WHERE m."Date" >= '2020-01-01'
        GROUP BY m.StadiumName, m.City, s.Capacity
        ORDER BY MatchCount DESC
    $q11$),

    (12, 'Complex multi-table match analysis', $q12$
        SELECT m.MatchID, m."Date",
               t1.TeamName as Team1, p1.TeamRuns as Team1Runs,
               t2.TeamName as Team2, p2.TeamRuns as Team2Runs,
               CASE WHEN p1.Winner = '1' THEN t1.TeamName ELSE t2.TeamName END as Winner,
               pl."Name" as ManOfTheMatch
        FROM "Match" m
        INNER JOIN Played p1 ON m.MatchID = p1.MatchID AND p1.Winner = '1'
        INNER JOIN Played p2 ON m.MatchID = p2.MatchID AND p2.Winner = '0'
        INNER JOIN Teams t1 ON p1.TeamID = t1.TeamID
        INNER JOIN Teams t2 ON p2.TeamID = t2.TeamID
        LEFT JOIN Players pl ON m.ManOfTheMatch = pl.PlayerID
        WHERE m."Date" BETWEEN '2020-01-01' AND '2022-12-31'
        ORDER BY m."Date" DESC
    $q12$),

    (13, 'IPL champions and season stats', $q13$
        SELECT i."Year", i.ChampionTeam, t.TeamName, i.TitleSponsor,
               pl."Name" as ManOfTheSeries,
               COUNT(DISTINCT m.MatchID) as TotalMatches
        FROM IPL i
        INNER JOIN Teams t ON i.ChampionTeam = t.TeamID
        LEFT JOIN Players pl ON i.ManOfTheSeries = pl.PlayerID
        LEFT JOIN "Match" m ON EXTRACT(YEAR FROM m."Date") = i."Year"
        WHERE i."Year" BETWEEN 2015 AND 2022
        GROUP BY i."Year", i.ChampionTeam, t.TeamName, i.TitleSponsor, pl."Name"
        ORDER BY i."Year" DESC
    $q13$),

    (14, 'Umpire assignment analysis', $q14$
        SELECT up.UmpireID, u."Name", u.Country,
               COUNT(up.MatchID) as MatchesUmpired,
               COUNT(DISTINCT EXTRACT(YEAR FROM m."Date")) as SeasonsCovered
        FROM UmpiredBy up
        INNER JOIN Umpire u ON up.UmpireID = u.UmpireID
        INNER JOIN "Match" m ON up.MatchID = m.MatchID
        WHERE m."Date" >= '2020-01-01'
        GROUP BY up.UmpireID, u."Name", u.Country
        ORDER BY MatchesUmpired DESC
    $q14$),

    (15, 'Player market value trend', $q15$
        SELECT p.PlayerID, p."Name", p.Nationality,
               AVG(ypd.PlayerPrice) as AvgPrice,
               MAX(ypd.PlayerPrice) as MaxPrice,
               MIN(ypd.PlayerPrice) as MinPrice,
               COUNT(DISTINCT ypd."Year") as SeasonCount
        FROM YearwisePlayerDetails ypd
        INNER JOIN Players p ON ypd.PlayerID = p.PlayerID
        WHERE ypd."Year" >= 2020
        GROUP BY p.PlayerID, p."Name", p.Nationality
        HAVING COUNT(DISTINCT ypd."Year") >= 2
        ORDER BY AvgPrice DESC
    $q15$);

    v_total_runs := v_warmup_runs + v_measured_runs;

    FOR q IN
        SELECT query_id, query_name, query_sql
        FROM benchmark_queries
        ORDER BY query_id
    LOOP
        FOR i IN 1..v_total_runs LOOP
            v_explain_sql := format('EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) %s', q.query_sql);
            EXECUTE v_explain_sql INTO v_plan;

            INSERT INTO benchmark_query_log (
                benchmark_tag,
                query_id,
                query_name,
                run_type,
                run_no,
                planning_time_ms,
                execution_time_ms,
                total_time_ms,
                rows_returned,
                top_node_type,
                shared_hit_blocks,
                shared_read_blocks,
                benchmark_started_at
            )
            VALUES (
                v_benchmark_tag,
                q.query_id,
                q.query_name,
                CASE WHEN i <= v_warmup_runs THEN 'warmup' ELSE 'measured' END,
                CASE WHEN i <= v_warmup_runs THEN i ELSE i - v_warmup_runs END,
                (v_plan #>> '{0,Planning Time}')::NUMERIC,
                (v_plan #>> '{0,Execution Time}')::NUMERIC,
                ((v_plan #>> '{0,Planning Time}')::NUMERIC + (v_plan #>> '{0,Execution Time}')::NUMERIC),
                COALESCE((v_plan #>> '{0,Plan,Actual Rows}')::BIGINT, 0),
                v_plan #>> '{0,Plan,Node Type}',
                COALESCE((v_plan #>> '{0,Plan,Shared Hit Blocks}')::BIGINT, 0),
                COALESCE((v_plan #>> '{0,Plan,Shared Read Blocks}')::BIGINT, 0),
                v_started_at
            );
        END LOOP;
    END LOOP;
END
$bench$;

WITH latest_tag AS (
    SELECT benchmark_tag
    FROM benchmark_query_log
    ORDER BY log_id DESC
    LIMIT 1
)
SELECT
    l.query_id,
    l.query_name,
    l.benchmark_tag,
    COUNT(*) AS measured_runs,
    ROUND(MIN(l.execution_time_ms), 3) AS min_exec_ms,
    ROUND(PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY l.execution_time_ms)::NUMERIC, 3) AS median_exec_ms,
    ROUND(AVG(l.execution_time_ms), 3) AS avg_exec_ms,
    ROUND(PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY l.execution_time_ms)::NUMERIC, 3) AS p95_exec_ms,
    ROUND(MAX(l.execution_time_ms), 3) AS max_exec_ms,
    ROUND(AVG(l.planning_time_ms), 3) AS avg_planning_ms
FROM benchmark_query_log l
WHERE l.run_type = 'measured'
  AND l.benchmark_tag = (SELECT benchmark_tag FROM latest_tag)
GROUP BY l.query_id, l.query_name, l.benchmark_tag
ORDER BY l.query_id;