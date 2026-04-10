package org.springframework.samples.petclinic.petservice;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.annotation.Bean;
import org.springframework.web.client.RestClient;

@SpringBootApplication
public class PetServiceApplication {

    public static void main(String[] args) {
        SpringApplication.run(PetServiceApplication.class, args);
    }

    @Bean
    public RestClient ownerServiceRestClient(
            @org.springframework.beans.factory.annotation.Value("${owner.service.url:http://localhost:8081}") String ownerServiceUrl) {
        return RestClient.builder().baseUrl(ownerServiceUrl).build();
    }
}
