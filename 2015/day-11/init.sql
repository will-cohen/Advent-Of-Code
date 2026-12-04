-- Day 11: Corporate Policy
-- Run with make init YEAR=2015 DAY=11 DATA=example, or omit DATA for the puzzle input.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-11/' :data '.dat'

BEGIN;
DROP SCHEMA IF EXISTS day_11 CASCADE;
CREATE SCHEMA day_11;

-- Store the previous password as text; its fixed width is part of the rules.
CREATE TABLE day_11.raw (
    line_no integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    password text NOT NULL CHECK (password ~ '^[a-z]{8}$')
);

COPY day_11.raw (password) FROM :'input_path';

-- Increment the password as an eight-character base-26 counter with carry.
CREATE FUNCTION day_11.increment_password(password text)
RETURNS text
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    position integer := length(password);
    character_code integer;
BEGIN
    -- Carry left over trailing z characters; reset those positions to a.
    WHILE position > 0 LOOP
        character_code := ascii(substr(password, position, 1));
        IF character_code < ascii('z') THEN
            RETURN substr(password, 1, position - 1)
                || chr(character_code + 1)
                || repeat('a', length(password) - position);
        END IF;
        position := position - 1;
    END LOOP;

    RETURN repeat('a', length(password));
END
$$;

-- Apply all three policy rules to a candidate password.
CREATE FUNCTION day_11.password_is_valid(password text)
RETURNS boolean
LANGUAGE sql
IMMUTABLE
STRICT
AS $$
    SELECT
        password !~ '[iol]'
        AND password ~ '(abc|bcd|cde|def|efg|fgh|ghi|hij|ijk|jkl|klm|lmn|mno|nop|opq|pqr|qrs|rst|stu|tuv|uvw|vwx|wxy|xyz)'
        AND (
            SELECT count(DISTINCT pair_match.matches[1]) >= 2
            FROM regexp_matches(password, '([a-z])\1', 'g') AS pair_match(matches)
        )
$$;

-- Fail early for malformed or ambiguous inputs.
DO $$
BEGIN
    IF (SELECT count(*) FROM day_11.raw) <> 1 THEN
        RAISE EXCEPTION 'day_11: input must contain exactly one password';
    END IF;
END
$$;

COMMIT;
