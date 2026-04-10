package org.springframework.samples.petclinic.gateway.client;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.samples.petclinic.gateway.dto.VetDto;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;

import java.util.List;

@Component
public class VetServiceClient {

    private final RestClient restClient;

    public VetServiceClient(@Qualifier("vetRestClient") RestClient restClient) {
        this.restClient = restClient;
    }

    public List<VetDto> findVets() {
        return restClient.get()
            .uri("/vets")
            .retrieve()
            .body(new ParameterizedTypeReference<List<VetDto>>() {});
    }
}
