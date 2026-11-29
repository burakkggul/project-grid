-- Günlük bulmacalar (GDD 02 §2, 05 §5). Önceden üretilir, seed gizlidir.
CREATE TABLE dailies (
    date        date        PRIMARY KEY,
    puzzle_no   integer     NOT NULL UNIQUE,
    rule        text        NOT NULL,
    -- Bulmaca tanımı, seed dahil (core Puzzle.toJson). İstemciye yalnızca
    -- resmî deneme başlayınca verilir.
    puzzle      jsonb       NOT NULL,
    created_at  timestamptz NOT NULL DEFAULT now()
);
