package org.springframework.samples.petclinic.visitservice;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.annotation.Bean;
import org.springframework.web.client.RestClient;

@SpringBootApplication
public class VisitServiceApplication {

    public static void main(String[] args) {
        SpringApplication.run(VisitServiceApplication.class, args);
    }

    @Bean
    public RestClient petServiceRestClient(
            @Value("${pet.service.url:http://localhost:8082}") String petServiceUrl) {
        return RestClient.builder().baseUrl(petServiceUrl).build();
    }
}
