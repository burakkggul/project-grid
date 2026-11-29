package com.gulbyte.ikizle.auth;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Base64;
import java.util.HexFormat;
import java.util.Optional;
import java.util.UUID;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.JwsHeader;
import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionTemplate;

import com.gulbyte.ikizle.user.DisplayNames;
import com.gulbyte.ikizle.user.User;
import com.gulbyte.ikizle.user.UserRepository;

/**
 * Anonim hesap ve token'lar (GDD 05 §4.1).
 *
 * İlk açılışta uygulama rastgele bir kurulum kimliği üretir ve saklar. Aynı
 * kimlikle tekrar gelinirse aynı hesaba girilir: token'lar kaybolsa da hesap
 * kaybolmaz. Kimliğin yalnızca SHA-256 özeti saklanır.
 */
@Service
public class AuthService {

	private static final Logger log = LoggerFactory.getLogger(AuthService.class);

	static final String INSTALL = "install";

	/** Yenileme token'ı geçersiz, süresi dolmuş ya da iptal edilmiş. */
	public static class InvalidRefreshToken extends RuntimeException {

		InvalidRefreshToken(String message) {
			super(message);
		}

	}

	private final JdbcClient jdbc;
	private final UserRepository users;
	private final RefreshTokenRepository refreshTokens;
	private final JwtEncoder encoder;
	private final AuthProperties props;
	private final Clock clock;
	private final TransactionTemplate tx;
	private final SecureRandom random = new SecureRandom();

	public AuthService(JdbcClient jdbc, UserRepository users, RefreshTokenRepository refreshTokens,
			JwtEncoder encoder, AuthProperties props, Clock clock, TransactionTemplate tx) {
		this.jdbc = jdbc;
		this.users = users;
		this.refreshTokens = refreshTokens;
		this.encoder = encoder;
		this.props = props;
		this.clock = clock;
		this.tx = tx;
	}

	/**
	 * Kurulum kimliğiyle giriş. Kimlik yeniyse hesap açılır.
	 *
	 * @param country cihaz bölgesi (ISO alfa-2) ya da {@code null}
	 * @param lang varsayılan adın dili ("tr" / diğerleri İngilizce)
	 */
	public Tokens anonymous(String installId, String country, String lang) {
		String subject = sha256Hex(installId);
		try {
			return tx.execute(s -> signIn(subject, country, lang));
		}
		catch (DuplicateKeyException e) {
			// Aynı kimlikle iki istek aynı anda hesap açmaya çalıştı: ikincisi
			// artık var olan hesaba girer.
			return tx.execute(s -> signIn(subject, country, lang));
		}
	}

	private Tokens signIn(String subject, String country, String lang) {
		Optional<UUID> existing = jdbc.sql("SELECT user_id FROM auth_identities WHERE provider = ? AND subject = ?")
			.params(INSTALL, subject)
			.query(UUID.class)
			.optional();
		User user;
		if (existing.isPresent()) {
			user = users.find(existing.get()).orElseThrow();
		}
		else {
			user = new User(UUID.randomUUID(), DisplayNames.random(lang, random), country, clock.instant());
			users.insert(user);
			jdbc.sql("INSERT INTO auth_identities (provider, subject, user_id) VALUES (?, ?, ?)")
				.params(INSTALL, subject, user.id())
				.update();
		}
		return issue(user);
	}

	/**
	 * Yenileme token'ı karşılığında yeni token çifti. Eski token iptal edilir.
	 * İptal edilmiş bir token gelirse çalınmış olabilir: kullanıcının bütün
	 * token'ları iptal edilir, uygulama yeniden giriş yapar.
	 */
	@Transactional(noRollbackFor = InvalidRefreshToken.class)
	public Tokens refresh(String refreshToken) {
		byte[] hash = sha256(refreshToken);
		Instant now = clock.instant();
		RefreshTokenRepository.Row row = refreshTokens.findForUpdate(hash)
			.orElseThrow(() -> new InvalidRefreshToken("bilinmeyen token"));
		if (row.revokedAt() != null) {
			refreshTokens.revokeAll(row.userId(), now);
			log.warn("İptal edilmiş yenileme token'ı tekrar kullanıldı, kullanıcının token'ları iptal edildi: {}",
					row.userId());
			throw new InvalidRefreshToken("iptal edilmiş token");
		}
		if (!row.expiresAt().isAfter(now)) {
			throw new InvalidRefreshToken("süresi dolmuş token");
		}
		refreshTokens.revoke(hash, now);
		User user = users.find(row.userId()).orElseThrow(() -> new InvalidRefreshToken("hesap yok"));
		return issue(user);
	}

	private Tokens issue(User user) {
		Instant now = clock.instant();
		JwtClaimsSet claims = JwtClaimsSet.builder()
			.issuer(AuthProperties.ISSUER)
			.subject(user.id().toString())
			.id(UUID.randomUUID().toString())
			.issuedAt(now)
			.expiresAt(now.plus(props.accessTtl()))
			.build();
		String access = encoder
			.encode(JwtEncoderParameters.from(JwsHeader.with(MacAlgorithm.HS256).build(), claims))
			.getTokenValue();
		byte[] raw = new byte[32];
		random.nextBytes(raw);
		String refresh = Base64.getUrlEncoder().withoutPadding().encodeToString(raw);
		refreshTokens.insert(sha256(refresh), user.id(), now, now.plus(props.refreshTtl()));
		return new Tokens(access, refresh, props.accessTtl().toSeconds(),
				new Tokens.UserInfo(user.id(), user.displayName(), user.country()));
	}

	@Scheduled(cron = "0 30 3 * * *", zone = "UTC")
	public void purgeExpiredRefreshTokens() {
		int n = refreshTokens.deleteExpired(clock.instant().minus(Duration.ofDays(7)));
		if (n > 0) {
			log.info("{} eski yenileme token'ı silindi", n);
		}
	}

	static byte[] sha256(String text) {
		try {
			return MessageDigest.getInstance("SHA-256").digest(text.getBytes(StandardCharsets.UTF_8));
		}
		catch (NoSuchAlgorithmException e) {
			throw new IllegalStateException(e);
		}
	}

	static String sha256Hex(String text) {
		return HexFormat.of().formatHex(sha256(text));
	}

}
