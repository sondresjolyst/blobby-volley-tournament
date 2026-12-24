-- Turns 0024_paused_1v1.sql back. The migration runner does not read this folder. Run the whole file
-- by hand with psql. It is one transaction. It fails when two players have a held match and another
-- open 1v1 match with each other, or when a match was cancelled by a player. End those first.
BEGIN;

DROP INDEX matches_one_open_1v1_idx;
CREATE UNIQUE INDEX matches_one_open_1v1_idx ON matches (least(player1_id, player2_id), greatest(player1_id, player2_id))
    WHERE tournament_id IS NULL AND state IN ('upcoming', 'called', 'started');
ALTER TABLE matches
    DROP CONSTRAINT matches_cancel_reason_check,
    ADD CONSTRAINT matches_cancel_reason_check CHECK (cancel_reason IN ('admin', 'declined', 'withdrawn'));
ALTER TABLE matches DROP CONSTRAINT matches_paused_1v1, DROP COLUMN paused;
DELETE FROM schema_migrations WHERE name = '0024_paused_1v1.sql';

COMMIT;
