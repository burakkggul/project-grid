package com.gulbyte.ikizle.engine;

/** Program çalışmadı, zaman aşımına uğradı ya da beklenmeyen çıktı verdi. */
public class EngineException extends RuntimeException {

	public EngineException(String message) {
		super(message);
	}

	public EngineException(String message, Throwable cause) {
		super(message, cause);
	}

}
