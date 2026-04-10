package org.springframework.samples.petclinic.ownerservice.web;

import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.samples.petclinic.ownerservice.model.Owner;
import org.springframework.samples.petclinic.ownerservice.repository.OwnerRepository;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.util.Collection;

@RestController
@RequestMapping("/owners")
public class OwnerRestController {

    private final OwnerRepository ownerRepository;

    public OwnerRestController(OwnerRepository ownerRepository) {
        this.ownerRepository = ownerRepository;
    }

    @GetMapping
    public Collection<Owner> findOwners(@RequestParam(value = "lastName", defaultValue = "") String lastName) {
        return ownerRepository.findByLastName(lastName);
    }

    @GetMapping("/{id}")
    public Owner findOwner(@PathVariable int id) {
        return ownerRepository.findById(id)
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND,
                "Owner with id " + id + " not found"));
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public Owner createOwner(@Valid @RequestBody Owner owner) {
        return ownerRepository.save(owner);
    }

    @PutMapping("/{id}")
    public Owner updateOwner(@PathVariable int id, @Valid @RequestBody Owner owner) {
        ownerRepository.findById(id)
            .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND,
                "Owner with id " + id + " not found"));
        owner.setId(id);
        return ownerRepository.save(owner);
    }
}
