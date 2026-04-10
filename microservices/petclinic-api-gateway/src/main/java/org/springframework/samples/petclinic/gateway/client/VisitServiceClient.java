package org.springframework.samples.petclinic.gateway.client;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.samples.petclinic.gateway.dto.VisitDto;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;

import java.util.List;

@Component
public class VisitServiceClient {

    private final RestClient restClient;

    public VisitServiceClient(@Qualifier("visitRestClient") RestClient restClient) {
        this.restClient = restClient;
    }

    public List<VisitDto> findVisitsByPet(int petId) {
        return restClient.get()
            .uri("/pets/{petId}/visits", petId)
            .retrieve()
            .body(new ParameterizedTypeReference<List<VisitDto>>() {});
    }

    public VisitDto createVisit(int ownerId, int petId, VisitDto visit) {
        return restClient.post()
            .uri("/owners/{ownerId}/pets/{petId}/visits", ownerId, petId)
            .body(visit)
            .retrieve()
            .body(VisitDto.class);
    }
}
