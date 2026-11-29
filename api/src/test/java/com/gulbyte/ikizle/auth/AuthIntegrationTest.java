package com.gulbyte.ikizle.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.Base64;
import java.util.UUID;

import javax.crypto.spec.SecretKeySpec;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.JwsHeader;
import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.security.oauth2.jwt.NimbusJwtEncoder;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;

import com.gulbyte.ikizle.TestClock;
import com.gulbyte.ikizle.TestcontainersConfiguration;
import com.nimbusds.jose.jwk.source.ImmutableSecret;

import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

@SpringBootTest
@AutoConfigureMockMvc
@Import({ TestcontainersConfiguration.class, TestClock.class })
class AuthIntegrationTest {

	@Autowired
	MockMvc mvc;

	@Autowired
	JsonMapper json;

	@Autowired
	TestClock.MutableClock clock;

	private ResultActions anonymous(String body) throws Exception {
		return mvc.perform(post("/api/v1/auth/anonymous").contentType(MediaType.APPLICATION_JSON).content(body));
	}

	private JsonNode signIn(String installId) throws Exception {
		String body = anonymous("{\"installId\":\"" + installId + "\",\"country\":\"TR\",\"lang\":\"tr\"}")
			.andExpect(status().isOk())
			.andReturn()
			.getResponse()
			.getContentAsString();
		return json.readTree(body);
	}

	private ResultActions refresh(String token) throws Exception {
		return mvc.perform(post("/api/v1/auth/refresh").contentType(MediaType.APPLICATION_JSON)
			.content("{\"refreshToken\":\"" + token + "\"}"));
	}

	private ResultActions me(String access) throws Exception {
		return mvc.perform(get("/api/v1/me").header("Authorization", "Bearer " + access));
	}

	private static String newInstallId() {
		return UUID.randomUUID().toString();
	}

	@Test
	void ilkGiristeHesapAcilirAyniKimlikAyniHesap() throws Exception {
		String install = newInstallId();
		JsonNode first = signIn(install);
		assertThat(first.get("user").get("country").asString()).isEqualTo("TR");
		assertThat(first.get("user").get("displayName").asString()).matches("\\p{L}+ \\p{L}+ \\d{2}");
		assertThat(first.get("expiresIn").asLong()).isEqualTo(3600);

		JsonNode again = signIn(install);
		assertThat(again.get("user").get("id")).isEqualTo(first.get("user").get("id"));
		assertThat(again.get("accessToken")).isNotEqualTo(first.get("accessToken"));

		JsonNode other = signIn(newInstallId());
		assertThat(other.get("user").get("id")).isNotEqualTo(first.get("user").get("id"));
	}

	@Test
	void profilTokenIster() throws Exception {
		mvc.perform(get("/api/v1/me")).andExpect(status().isUnauthorized());
		JsonNode t = signIn(newInstallId());
		me(t.get("accessToken").asString()).andExpect(status().isOk())
			.andExpect(jsonPath("$.id").value(t.get("user").get("id").asString()))
			.andExpect(jsonPath("$.displayName").value(t.get("user").get("displayName").asString()));
	}

	@Test
	void yenilemeTokenTekKullanimlikTekrarKullanimdaHepsiIptal() throws Exception {
		JsonNode t = signIn(newInstallId());
		String r1 = t.get("refreshToken").asString();
		String body = refresh(r1).andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
		String r2 = json.readTree(body).get("refreshToken").asString();
		me(json.readTree(body).get("accessToken").asString()).andExpect(status().isOk());

		// Eski token tekrar geldi: çalınmış olabilir. Yenisi de iptal olur.
		refresh(r1).andExpect(status().isUnauthorized());
		refresh(r2).andExpect(status().isUnauthorized());
	}

	@Test
	void bilinmeyenYenilemeTokeni() throws Exception {
		refresh("yok-boyle-bir-token").andExpect(status().isUnauthorized());
	}

	@Test
	void hataliGirisIstegi() throws Exception {
		anonymous("{\"installId\":\"kisa\"}").andExpect(status().isBadRequest());
		anonymous("{\"installId\":\"" + newInstallId() + "\",\"country\":\"tr\"}").andExpect(status().isBadRequest());
		anonymous("{}").andExpect(status().isBadRequest());
	}

	@Test
	void hesapSilinince() throws Exception {
		String install = newInstallId();
		JsonNode t = signIn(install);
		String access = t.get("accessToken").asString();
		mvc.perform(delete("/api/v1/me").header("Authorization", "Bearer " + access)).andExpect(status().isNoContent());
		me(access).andExpect(status().isUnauthorized());
		refresh(t.get("refreshToken").asString()).andExpect(status().isUnauthorized());
		// Aynı kurulum kimliği artık yeni bir hesap açar.
		assertThat(signIn(install).get("user").get("id")).isNotEqualTo(t.get("user").get("id"));
	}

	@Test
	void baskaAnahtarlaImzalanmisTokenReddedilir() throws Exception {
		byte[] key = Base64.getDecoder().decode("YmFza2EtYmlyLWFuYWh0YXItYmFza2EtYmlyLWFuYWh0YXI=");
		var encoder = new NimbusJwtEncoder(new ImmutableSecret<>(new SecretKeySpec(key, "HmacSHA256")));
		JwtClaimsSet claims = JwtClaimsSet.builder()
			.issuer(AuthProperties.ISSUER)
			.subject(UUID.randomUUID().toString())
			.issuedAt(clock.instant())
			.expiresAt(clock.instant().plusSeconds(600))
			.build();
		String forged = encoder.encode(JwtEncoderParameters.from(JwsHeader.with(MacAlgorithm.HS256).build(), claims))
			.getTokenValue();
		me(forged).andExpect(status().isUnauthorized());
	}

}
