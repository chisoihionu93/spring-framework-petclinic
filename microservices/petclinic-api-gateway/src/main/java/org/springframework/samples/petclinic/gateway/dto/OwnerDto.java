package org.springframework.samples.petclinic.gateway.dto;

import jakarta.validation.constraints.NotEmpty;

import java.util.ArrayList;
import java.util.List;

/**
 * Composite DTO that mirrors the Owner model the JSP views expect.
 * The pets list is populated by the api-gateway from pet-service + visit-service.
 */
public class OwnerDto {

    private Integer id;

    @NotEmpty
    private String firstName;

    @NotEmpty
    private String lastName;

    @NotEmpty
    private String address;

    @NotEmpty
    private String city;

    @NotEmpty
    private String telephone;

    private List<PetDto> pets = new ArrayList<>();

    public Integer getId() { return id; }
    public void setId(Integer id) { this.id = id; }

    public String getFirstName() { return firstName; }
    public void setFirstName(String firstName) { this.firstName = firstName; }

    public String getLastName() { return lastName; }
    public void setLastName(String lastName) { this.lastName = lastName; }

    public String getAddress() { return address; }
    public void setAddress(String address) { this.address = address; }

    public String getCity() { return city; }
    public void setCity(String city) { this.city = city; }

    public String getTelephone() { return telephone; }
    public void setTelephone(String telephone) { this.telephone = telephone; }

    public List<PetDto> getPets() { return pets; }
    public void setPets(List<PetDto> pets) { this.pets = pets; }

    public boolean isNew() { return id == null; }

    /** Helper mirroring the monolith Owner.getPet(name, ignoreNew) used by PetValidator. */
    public PetDto getPet(String petName, boolean ignoreNew) {
        for (PetDto pet : pets) {
            if (!ignoreNew || !pet.isNew()) {
                if (petName.equalsIgnoreCase(pet.getName())) {
                    return pet;
                }
            }
        }
        return null;
    }
}
