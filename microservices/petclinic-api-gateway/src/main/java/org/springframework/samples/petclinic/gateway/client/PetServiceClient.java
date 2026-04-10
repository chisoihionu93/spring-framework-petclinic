package org.springframework.samples.petclinic.gateway.client;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.http.HttpStatus;
import org.springframework.samples.petclinic.gateway.dto.PetDto;
import org.springframework.samples.petclinic.gateway.dto.PetTypeDto;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;

@Component
public class PetServiceClient {

    private final RestClient restClient;

    public PetServiceClient(@Qualifier("petRestClient") RestClient restClient) {
        this.restClient = restClient;
    }

    public List<PetTypeDto> findPetTypes() {
        return restClient.get()
            .uri("/pet-types")
            .retrieve()
            .body(new ParameterizedTypeReference<List<PetTypeDto>>() {});
    }

    public PetDto findPetById(int id) {
        return restClient.get()
            .uri("/pets/{id}", id)
            .retrieve()
            .onStatus(status -> status.value() == 404, (req, res) -> {
                throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Pet " + id + " not found");
            })
            .body(PetDto.class);
    }

    public List<PetDto> findPetsByOwner(int ownerId) {
        return restClient.get()
            .uri("/owners/{ownerId}/pets", ownerId)
            .retrieve()
            .body(new ParameterizedTypeReference<List<PetDto>>() {});
    }

    public PetDto createPet(int ownerId, PetDto pet) {
        return restClient.post()
            .uri("/owners/{ownerId}/pets", ownerId)
            .body(pet)
            .retrieve()
            .body(PetDto.class);
    }

    public PetDto updatePet(int ownerId, int petId, PetDto pet) {
        return restClient.put()
            .uri("/owners/{ownerId}/pets/{petId}", ownerId, petId)
            .body(pet)
            .retrieve()
            .body(PetDto.class);
    }
}
