package org.springframework.samples.petclinic.petservice.client;

import org.springframework.http.HttpStatusCode;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;

/**
 * HTTP client for validating owner existence via owner-service.
 * Calls owner-service GET /owners/{id} before allowing a pet to be saved.
 */
@Component
public class OwnerServiceClient {

    private final RestClient restClient;

    public OwnerServiceClient(RestClient ownerServiceRestClient) {
        this.restClient = ownerServiceRestClient;
    }

    /**
     * Returns true if owner-service reports the owner exists (HTTP 200).
     */
    public boolean ownerExists(int ownerId) {
        try {
            restClient.get()
                .uri("/owners/{id}", ownerId)
                .retrieve()
                .onStatus(HttpStatusCode::is4xxClientError, (req, res) -> {
                    throw new OwnerNotFoundException(ownerId);
                })
                .toBodilessEntity();
            return true;
        } catch (OwnerNotFoundException e) {
            return false;
        }
    }

    public static class OwnerNotFoundException extends RuntimeException {
        public OwnerNotFoundException(int ownerId) {
            super("Owner " + ownerId + " not found");
        }
    }
}
