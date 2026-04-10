package org.springframework.samples.petclinic.visitservice.web;

import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.samples.petclinic.visitservice.client.PetServiceClient;
import org.springframework.samples.petclinic.visitservice.model.Visit;
import org.springframework.samples.petclinic.visitservice.repository.VisitRepository;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;

@RestController
public class VisitRestController {

    private final VisitRepository visitRepository;
    private final PetServiceClient petServiceClient;

    public VisitRestController(VisitRepository visitRepository,
                               PetServiceClient petServiceClient) {
        this.visitRepository = visitRepository;
        this.petServiceClient = petServiceClient;
    }

    @GetMapping("/pets/{petId}/visits")
    public List<Visit> getVisits(@PathVariable int petId) {
        return visitRepository.findByPetId(petId);
    }

    @PostMapping("/owners/{ownerId}/pets/{petId}/visits")
    @ResponseStatus(HttpStatus.CREATED)
    public Visit createVisit(@PathVariable int ownerId,
                             @PathVariable int petId,
                             @Valid @RequestBody Visit visit) {
        if (!petServiceClient.petExists(petId)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND,
                "Pet with id " + petId + " not found");
        }
        visit.setPetId(petId);
        return visitRepository.save(visit);
    }
}
