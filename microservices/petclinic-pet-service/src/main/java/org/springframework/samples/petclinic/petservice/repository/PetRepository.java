package org.springframework.samples.petclinic.petservice.repository;

import org.springframework.data.repository.Repository;
import org.springframework.samples.petclinic.petservice.model.Pet;

import java.util.List;
import java.util.Optional;

public interface PetRepository extends Repository<Pet, Integer> {

    Optional<Pet> findById(Integer id);

    List<Pet> findByOwnerId(Integer ownerId);

    Pet save(Pet pet);
}
