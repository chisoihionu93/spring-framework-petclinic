package org.springframework.samples.petclinic.visitservice.repository;

import org.springframework.data.repository.Repository;
import org.springframework.samples.petclinic.visitservice.model.Visit;

import java.util.List;

public interface VisitRepository extends Repository<Visit, Integer> {

    List<Visit> findByPetId(Integer petId);

    Visit save(Visit visit);
}
