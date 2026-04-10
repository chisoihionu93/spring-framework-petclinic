package org.springframework.samples.petclinic.gateway.dto;

import java.util.ArrayList;
import java.util.List;

/**
 * Simple wrapper matching the monolith's {@code Vets} class so the existing
 * vetList.jsp can use {@code ${vets.vetList}} without modification.
 */
public class VetsDto {

    private final List<VetDto> vetList = new ArrayList<>();

    public List<VetDto> getVetList() {
        return vetList;
    }
}
