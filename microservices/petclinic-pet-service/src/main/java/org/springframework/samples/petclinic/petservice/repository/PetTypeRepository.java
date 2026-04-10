package org.springframework.samples.petclinic.petservice.repository;

import org.springframework.data.repository.Repository;
import org.springframework.samples.petclinic.petservice.model.PetType;

import java.util.List;

public interface PetTypeRepository extends Repository<PetType, Integer> {

    List<PetType> findAll();
}
