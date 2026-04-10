package org.springframework.samples.petclinic.visitservice.client;

import org.springframework.http.HttpStatusCode;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;

/**
 * HTTP client for validating pet existence via pet-service.
 * Called before allowing a visit to be saved.
 */
@Component
public class PetServiceClient {

    private final RestClient restClient;

    public PetServiceClient(RestClient petServiceRestClient) {
        this.restClient = petServiceRestClient;
    }

    /**
     * Returns true if pet-service reports the pet exists (HTTP 200).
     */
    public boolean petExists(int petId) {
        try {
            restClient.get()
                .uri("/pets/{id}", petId)
                .retrieve()
                .onStatus(HttpStatusCode::is4xxClientError, (req, res) -> {
                    throw new PetNotFoundException(petId);
                })
                .toBodilessEntity();
            return true;
        } catch (PetNotFoundException e) {
            return false;
        }
    }

    public static class PetNotFoundException extends RuntimeException {
        public PetNotFoundException(int petId) {
            super("Pet " + petId + " not found");
        }
    }
}
