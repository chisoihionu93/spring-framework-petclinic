package org.springframework.samples.petclinic.petservice.web;

import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.samples.petclinic.petservice.client.OwnerServiceClient;
import org.springframework.samples.petclinic.petservice.model.Pet;
import org.springframework.samples.petclinic.petservice.model.PetType;
import org.springframework.samples.petclinic.petservice.repository.PetRepository;
import org.springframework.samples.petclinic.petservice.repository.PetTypeRepository;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;

@RestController
public class PetRestController {

    private final PetRepository petRepository;
    private final PetTypeRepository petTypeRepository;
    private final OwnerServiceClient ownerServiceClient;

    public PetRestController(PetRepository petRepository,
                             PetTypeRepository petTypeRepository,
                             OwnerServiceClient ownerServiceClient) {
        this.petRepository = petRepository;
        this.petTypeRepository = petTypeRepository;
        this.ownerServiceClient = ownerServiceClient;
    }

    @GetMapping("/pet-types")
    public List<PetType> getPetTypes() {
        return petTypeRepository.findAll();
    }

    @GetMapping("/pets/{id}")
    public Pet getPet(@PathVariable int id) {
        return petRepository.findById(id)
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND,
                "Pet with id " + id + " not found"));
    }

    @GetMapping("/owners/{ownerId}/pets")
    public List<Pet> getPetsByOwner(@PathVariable int ownerId) {
        return petRepository.findByOwnerId(ownerId);
    }

    @PostMapping("/owners/{ownerId}/pets")
    @ResponseStatus(HttpStatus.CREATED)
    public Pet createPet(@PathVariable int ownerId, @Valid @RequestBody Pet pet) {
        if (!ownerServiceClient.ownerExists(ownerId)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND,
                "Owner with id " + ownerId + " not found");
        }
        pet.setOwnerId(ownerId);
        return petRepository.save(pet);
    }

    @PutMapping("/owners/{ownerId}/pets/{petId}")
    public Pet updatePet(@PathVariable int ownerId,
                         @PathVariable int petId,
                         @Valid @RequestBody Pet pet) {
        petRepository.findById(petId)
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND,
                "Pet with id " + petId + " not found"));
        if (!ownerServiceClient.ownerExists(ownerId)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND,
                "Owner with id " + ownerId + " not found");
        }
        pet.setId(petId);
        pet.setOwnerId(ownerId);
        return petRepository.save(pet);
    }
}
