-- Günlük resmî denemeler (GDD 02 §1, §9; 05 §5). Oyuncu başına günde bir.
-- start ile açılır (seed o an verilir), submit ile hamle dizisi gelir ve
-- sunucu `engine verify` ile skoru kendisi hesaplar.
CREATE TABLE attempts (
    user_id        uuid        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    date           date        NOT NULL REFERENCES dailies (date),
    started_at     timestamptz NOT NULL,
    submitted_at   timestamptz,
    -- İstemcinin ölçtüğü oyun süresi (hile istatistiği için, GDD 02 §9).
    duration_ms    bigint,
    moves          text,
    score          integer,
    max_tile       integer,
    moves_used     integer,
    stones_broken  integer,
    -- Hamle bütçesi bitti ya da tahta tıkandı. false: yarıda gönderildi.
    finished       boolean,
    -- Şüpheli skor: silinmez, sıralamada gizlenir.
    flagged        boolean     NOT NULL DEFAULT false,
    PRIMARY KEY (user_id, date)
);
CREATE INDEX attempts_date_score ON attempts (date, score DESC) WHERE submitted_at IS NOT NULL;
