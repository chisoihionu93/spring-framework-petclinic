package org.springframework.samples.petclinic.gateway;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.annotation.Bean;
import org.springframework.web.client.RestClient;

@SpringBootApplication
public class ApiGatewayApplication {

    public static void main(String[] args) {
        SpringApplication.run(ApiGatewayApplication.class, args);
    }

    @Bean("ownerRestClient")
    public RestClient ownerRestClient(
            @Value("${owner.service.url:http://localhost:8081}") String url) {
        return RestClient.builder().baseUrl(url).build();
    }

    @Bean("petRestClient")
    public RestClient petRestClient(
            @Value("${pet.service.url:http://localhost:8082}") String url) {
        return RestClient.builder().baseUrl(url).build();
    }

    @Bean("visitRestClient")
    public RestClient visitRestClient(
            @Value("${visit.service.url:http://localhost:8083}") String url) {
        return RestClient.builder().baseUrl(url).build();
    }

    @Bean("vetRestClient")
    public RestClient vetRestClient(
            @Value("${vet.service.url:http://localhost:8084}") String url) {
        return RestClient.builder().baseUrl(url).build();
    }
}
