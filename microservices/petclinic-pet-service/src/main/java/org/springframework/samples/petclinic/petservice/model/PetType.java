package org.springframework.samples.petclinic.petservice.model;

import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import org.springframework.samples.petclinic.common.model.NamedEntity;

@Entity
@Table(name = "types")
public class PetType extends NamedEntity {
}
