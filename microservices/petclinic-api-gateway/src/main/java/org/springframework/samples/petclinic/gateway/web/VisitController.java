package org.springframework.samples.petclinic.gateway.web;

import jakarta.validation.Valid;
import org.springframework.samples.petclinic.gateway.client.PetServiceClient;
import org.springframework.samples.petclinic.gateway.client.VisitServiceClient;
import org.springframework.samples.petclinic.gateway.dto.PetDto;
import org.springframework.samples.petclinic.gateway.dto.VisitDto;
import org.springframework.stereotype.Controller;
import org.springframework.validation.BindingResult;
import org.springframework.web.bind.WebDataBinder;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@Controller
public class VisitController {

    private final PetServiceClient petClient;
    private final VisitServiceClient visitClient;

    public VisitController(PetServiceClient petClient, VisitServiceClient visitClient) {
        this.petClient = petClient;
        this.visitClient = visitClient;
    }

    @InitBinder
    public void setAllowedFields(WebDataBinder dataBinder) {
        dataBinder.setDisallowedFields("id");
    }

    @ModelAttribute("visit")
    public VisitDto loadPetWithVisit(@PathVariable("petId") int petId, Map<String, Object> model) {
        PetDto pet = petClient.findPetById(petId);
        model.put("pet", pet);
        return new VisitDto();
    }

    @GetMapping("/owners/*/pets/{petId}/visits/new")
    public String initNewVisitForm() {
        return "pets/createOrUpdateVisitForm";
    }

    @PostMapping("/owners/{ownerId}/pets/{petId}/visits/new")
    public String processNewVisitForm(@Valid VisitDto visit,
                                      BindingResult result,
                                      @PathVariable("ownerId") int ownerId,
                                      @PathVariable("petId") int petId) {
        if (result.hasErrors()) {
            return "pets/createOrUpdateVisitForm";
        }
        visitClient.createVisit(ownerId, petId, visit);
        return "redirect:/owners/{ownerId}";
    }
}
