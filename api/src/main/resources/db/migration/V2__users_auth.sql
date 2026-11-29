-- Oyuncular ve kimlik (GDD 05 §4.1, §5). E-posta ya da gerçek ad tutulmaz.
CREATE TABLE users (
    id            uuid        PRIMARY KEY,
    display_name  text        NOT NULL,
    -- Cihaz bölge ayarı (ISO 3166-1 alfa-2), ülke sıralaması için. İsteğe bağlı.
    country       char(2),
    created_at    timestamptz NOT NULL DEFAULT now()
);

-- Hesaba giriş yolları. install: cihazda üretilen kurulum kimliği,
-- google: Google hesabı (sonra). Konu (subject) install için SHA-256 özetidir.
CREATE TABLE auth_identities (
    provider    text        NOT NULL,
    subject     text        NOT NULL,
    user_id     uuid        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    created_at  timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (provider, subject)
);
CREATE INDEX auth_identities_user ON auth_identities (user_id);

-- Yenileme token'ları. Yalnızca SHA-256 özeti saklanır. Her kullanımda
-- yenisi verilir; iptal edilmiş bir token tekrar gelirse (çalınma şüphesi)
-- kullanıcının bütün token'ları iptal edilir.
CREATE TABLE refresh_tokens (
    hash        bytea       PRIMARY KEY,
    user_id     uuid        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    created_at  timestamptz NOT NULL,
    expires_at  timestamptz NOT NULL,
    revoked_at  timestamptz
);
CREATE INDEX refresh_tokens_user ON refresh_tokens (user_id);
