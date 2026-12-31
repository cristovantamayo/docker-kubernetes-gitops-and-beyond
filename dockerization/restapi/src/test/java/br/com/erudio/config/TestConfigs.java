package br.com.restapi.config;

public interface TestConfigs {
    int SERVER_PORT = 8888;

    String HEADER_PARAM_AUTHORIZATION = "Authorization";
    String HEADER_PARAM_ORIGIN = "Origin";

    String ORIGIN_restapi = "https://www.restapi.com.br";
    String ORIGIN_SEMERU = "https://www.semeru.com.br";
    String ORIGIN_LOCAL = "http://localhost:8080";
}