-- Day 23: Opening the Turing Lock
-- Safe to rerun: drops and recreates the day_23 schema.
\if :{?data}
\else
    \set data data-set
\endif
\set input_path '/aoc/2015/day-23/' :data '.dat'

DROP SCHEMA IF EXISTS day_23 CASCADE;
CREATE SCHEMA day_23;

-- Keep each instruction in input order; the view below parses its operands.
CREATE TABLE day_23.raw (
    line_no     integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    instruction text NOT NULL
);

COPY day_23.raw (instruction) FROM :'input_path';

-- Normalize the six instruction forms into opcode, optional register, and
-- optional relative offset so both puzzle parts can use the same interpreter.
CREATE VIEW day_23.instructions AS
SELECT
    line_no,
    split_part(instruction, ' ', 1) AS opcode,
    CASE split_part(instruction, ' ', 1)
        WHEN 'hlf' THEN split_part(instruction, ' ', 2)
        WHEN 'tpl' THEN split_part(instruction, ' ', 2)
        WHEN 'inc' THEN split_part(instruction, ' ', 2)
        WHEN 'jie' THEN rtrim(split_part(instruction, ' ', 2), ',')
        WHEN 'jio' THEN rtrim(split_part(instruction, ' ', 2), ',')
    END AS register_name,
    CASE split_part(instruction, ' ', 1)
        WHEN 'jmp' THEN split_part(instruction, ' ', 2)::integer
        WHEN 'jie' THEN split_part(instruction, ' ', 3)::integer
        WHEN 'jio' THEN split_part(instruction, ' ', 3)::integer
    END AS offset
FROM day_23.raw;
