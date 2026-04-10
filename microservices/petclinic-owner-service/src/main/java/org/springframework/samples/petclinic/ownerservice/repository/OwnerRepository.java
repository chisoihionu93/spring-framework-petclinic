package org.springframework.samples.petclinic.ownerservice.repository;

import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.Repository;
import org.springframework.data.repository.query.Param;
import org.springframework.samples.petclinic.ownerservice.model.Owner;

import java.util.Collection;
import java.util.Optional;

public interface OwnerRepository extends Repository<Owner, Integer> {

    @Query("SELECT owner FROM Owner owner WHERE owner.lastName LIKE CONCAT(:lastName, '%') ESCAPE '\\'")
    Collection<Owner> findByLastName(@Param("lastName") String lastName);

    Optional<Owner> findById(Integer id);

    Owner save(Owner owner);
}
