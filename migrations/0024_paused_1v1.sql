-- A 1v1 match whose game the game server abandoned is paused. Its players are free again, so they
-- can play or train while the admin decides about the game. held: the match waits. resume: a
-- player asked to go on, and the match goes back to the game server when both players are free.
-- A tournament match is never paused.
ALTER TABLE matches
    ADD COLUMN paused text CHECK (paused IN ('held', 'resume')),
    ADD CONSTRAINT matches_paused_1v1 CHECK (paused IS NULL OR (state = 'started' AND tournament_id IS NULL));

-- A player of a paused 1v1 match can cancel it once the admin has decided about the game.
ALTER TABLE matches
    DROP CONSTRAINT matches_cancel_reason_check,
    ADD CONSTRAINT matches_cancel_reason_check CHECK (cancel_reason IN ('admin', 'declined', 'withdrawn', 'player'));

-- A held match does not keep the pair from a new 1v1 match. A match a player asked to resume does.
DROP INDEX matches_one_open_1v1_idx;
CREATE UNIQUE INDEX matches_one_open_1v1_idx ON matches (least(player1_id, player2_id), greatest(player1_id, player2_id))
    WHERE tournament_id IS NULL AND state IN ('upcoming', 'called', 'started') AND paused IS DISTINCT FROM 'held';

-- The 1v1 matches that wait for the admin now are paused.
UPDATE matches m SET paused = 'held'
WHERE m.tournament_id IS NULL AND m.state = 'started'
AND EXISTS (SELECT 1 FROM (SELECT g.number, g.status, g.source FROM match_games g WHERE g.match_id = m.id ORDER BY g.number DESC LIMIT 1) lg
    WHERE lg.number > m.game_base AND lg.status = 'abandoned' AND lg.source = 'server');
