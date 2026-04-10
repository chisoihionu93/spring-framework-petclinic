package org.springframework.samples.petclinic.vetservice.repository;

import org.springframework.data.repository.Repository;
import org.springframework.samples.petclinic.vetservice.model.Vet;

import java.util.Collection;

public interface VetRepository extends Repository<Vet, Integer> {

    Collection<Vet> findAll();
}
