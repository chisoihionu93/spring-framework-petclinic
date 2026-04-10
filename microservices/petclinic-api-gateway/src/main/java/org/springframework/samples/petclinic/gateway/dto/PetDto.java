package org.springframework.samples.petclinic.gateway.dto;

import com.fasterxml.jackson.annotation.JsonFormat;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

/**
 * DTO representing a pet, pre-populated with visits.
 * Mirrors the structure the JSP views expect: pet.name, pet.type.name,
 * pet.birthDate, pet.visits.
 */
public class PetDto {

    private Integer id;

    @NotEmpty
    private String name;

    @JsonFormat(pattern = "yyyy-MM-dd")
    private LocalDate birthDate;

    @NotNull
    private PetTypeDto type;

    private Integer ownerId;

    private List<VisitDto> visits = new ArrayList<>();

    public Integer getId() { return id; }
    public void setId(Integer id) { this.id = id; }

    public String getName() { return name; }
    public void setName(String name) { this.name = name; }

    public LocalDate getBirthDate() { return birthDate; }
    public void setBirthDate(LocalDate birthDate) { this.birthDate = birthDate; }

    public PetTypeDto getType() { return type; }
    public void setType(PetTypeDto type) { this.type = type; }

    public Integer getOwnerId() { return ownerId; }
    public void setOwnerId(Integer ownerId) { this.ownerId = ownerId; }

    public List<VisitDto> getVisits() { return visits; }
    public void setVisits(List<VisitDto> visits) { this.visits = visits; }

    public boolean isNew() { return id == null; }

    public PetDto getPet(String petName, boolean ignoreNew) {
        return null;
    }
}
