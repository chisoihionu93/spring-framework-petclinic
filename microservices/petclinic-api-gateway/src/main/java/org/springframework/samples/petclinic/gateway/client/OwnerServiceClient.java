package org.springframework.samples.petclinic.gateway.client;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.http.HttpStatus;
import org.springframework.samples.petclinic.gateway.dto.OwnerDto;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.server.ResponseStatusException;

import java.util.Collection;
import java.util.Collections;

@Component
public class OwnerServiceClient {

    private final RestClient restClient;

    public OwnerServiceClient(@Qualifier("ownerRestClient") RestClient restClient) {
        this.restClient = restClient;
    }

    public Collection<OwnerDto> findByLastName(String lastName) {
        return restClient.get()
            .uri("/owners?lastName={lastName}", lastName)
            .retrieve()
            .body(new ParameterizedTypeReference<Collection<OwnerDto>>() {});
    }

    public OwnerDto findOwnerById(int id) {
        return restClient.get()
            .uri("/owners/{id}", id)
            .retrieve()
            .onStatus(status -> status.value() == 404, (req, res) -> {
                throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Owner " + id + " not found");
            })
            .body(OwnerDto.class);
    }

    public OwnerDto createOwner(OwnerDto owner) {
        return restClient.post()
            .uri("/owners")
            .body(owner)
            .retrieve()
            .body(OwnerDto.class);
    }

    public OwnerDto updateOwner(int id, OwnerDto owner) {
        return restClient.put()
            .uri("/owners/{id}", id)
            .body(owner)
            .retrieve()
            .body(OwnerDto.class);
    }
}
