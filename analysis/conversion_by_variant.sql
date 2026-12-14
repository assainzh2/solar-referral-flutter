-- Experiment readout for Solar Home.
-- Standard SQL (CTEs, window function), tested on SQLite with synthetic events.

-- One row per event, as logged by the app's EventLogger.
CREATE TABLE events (
  event_id       TEXT      PRIMARY KEY,  -- lets the pipeline drop duplicate deliveries
  event_type     TEXT      NOT NULL CHECK (event_type IN ('exposure', 'tap', 'share', 'conversion')),
  user_id        TEXT      NOT NULL,
  experiment_key TEXT      NOT NULL,
  variant        TEXT      NOT NULL,
  occurred_at    TIMESTAMP NOT NULL
);

CREATE INDEX events_by_experiment ON events (experiment_key, variant, event_type, user_id);

-- Exposures, taps, shares, conversions and conversion rate per experiment and variant.
--
-- The unit is the user, because users are what we randomise: a user who opens
-- the screen five times is one exposed user, not five. Counts are users who did
-- the action at least once, and only actions at or after their first exposure
-- count. That keeps actions from before the experiment out of the numbers.
WITH exposed AS (
  SELECT
    experiment_key,
    variant,
    user_id,
    MIN(occurred_at) AS first_exposed_at,
    COUNT(*)         AS exposure_events
  FROM events
  WHERE event_type = 'exposure'
  GROUP BY experiment_key, variant, user_id
),
per_user AS (
  SELECT
    x.experiment_key,
    x.variant,
    x.user_id,
    x.exposure_events,
    MAX(CASE WHEN e.event_type = 'tap'        THEN 1 ELSE 0 END) AS tapped,
    MAX(CASE WHEN e.event_type = 'share'      THEN 1 ELSE 0 END) AS shared,
    MAX(CASE WHEN e.event_type = 'conversion' THEN 1 ELSE 0 END) AS converted
  FROM exposed x
  LEFT JOIN events e
    ON  e.user_id        = x.user_id
    AND e.experiment_key = x.experiment_key
    AND e.variant        = x.variant
    AND e.occurred_at   >= x.first_exposed_at
  GROUP BY x.experiment_key, x.variant, x.user_id, x.exposure_events
)
SELECT
  experiment_key,
  variant,
  COUNT(*)              AS exposed_users,
  SUM(exposure_events)  AS exposure_events,
  SUM(tapped)           AS tapping_users,
  SUM(shared)           AS sharing_users,
  SUM(converted)        AS converting_users,
  ROUND(1.0 * SUM(tapped)    / COUNT(*), 4) AS tap_rate,
  ROUND(1.0 * SUM(converted) / COUNT(*), 4) AS conversion_rate
FROM per_user
GROUP BY experiment_key, variant
ORDER BY experiment_key, variant;

-- Sample-ratio check: with 50/50 weights each variant should get about half of
-- the exposed users. A clear imbalance (e.g. 52/48 at this scale) points to a
-- logging or assignment bug, and the results should not be trusted until it is
-- explained.
SELECT
  experiment_key,
  variant,
  COUNT(DISTINCT user_id) AS exposed_users,
  ROUND(
    1.0 * COUNT(DISTINCT user_id)
      / SUM(COUNT(DISTINCT user_id)) OVER (PARTITION BY experiment_key),
    4
  ) AS share_of_exposed
FROM events
WHERE event_type = 'exposure'
GROUP BY experiment_key, variant
ORDER BY experiment_key, variant;
