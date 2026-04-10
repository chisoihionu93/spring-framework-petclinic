package org.springframework.samples.petclinic.gateway.web;

import jakarta.validation.Valid;
import org.springframework.samples.petclinic.gateway.client.OwnerServiceClient;
import org.springframework.samples.petclinic.gateway.client.PetServiceClient;
import org.springframework.samples.petclinic.gateway.dto.OwnerDto;
import org.springframework.samples.petclinic.gateway.dto.PetDto;
import org.springframework.samples.petclinic.gateway.dto.PetTypeDto;
import org.springframework.stereotype.Controller;
import org.springframework.ui.ModelMap;
import org.springframework.util.StringUtils;
import org.springframework.validation.BindingResult;
import org.springframework.web.bind.WebDataBinder;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@Controller
@RequestMapping("/owners/{ownerId}")
public class PetController {

    private static final String VIEWS_PETS_CREATE_OR_UPDATE_FORM = "pets/createOrUpdatePetForm";

    private final PetServiceClient petClient;
    private final OwnerServiceClient ownerClient;

    public PetController(PetServiceClient petClient, OwnerServiceClient ownerClient) {
        this.petClient = petClient;
        this.ownerClient = ownerClient;
    }

    @ModelAttribute("types")
    public List<PetTypeDto> populatePetTypes() {
        return petClient.findPetTypes();
    }

    @ModelAttribute("owner")
    public OwnerDto findOwner(@PathVariable("ownerId") int ownerId) {
        OwnerDto owner = ownerClient.findOwnerById(ownerId);
        owner.setPets(petClient.findPetsByOwner(ownerId));
        return owner;
    }

    @InitBinder("owner")
    public void initOwnerBinder(WebDataBinder dataBinder) {
        dataBinder.setDisallowedFields("id");
    }

    @InitBinder("pet")
    public void initPetBinder(WebDataBinder dataBinder) {
        dataBinder.setValidator(new PetValidator());
    }

    @GetMapping("/pets/new")
    public String initCreationForm(@ModelAttribute("owner") OwnerDto owner, ModelMap model) {
        PetDto pet = new PetDto();
        model.put("pet", pet);
        return VIEWS_PETS_CREATE_OR_UPDATE_FORM;
    }

    @PostMapping("/pets/new")
    public String processCreationForm(@ModelAttribute("owner") OwnerDto owner,
                                      @Valid PetDto pet,
                                      BindingResult result,
                                      @PathVariable("ownerId") int ownerId,
                                      ModelMap model) {
        if (StringUtils.hasLength(pet.getName()) && pet.isNew()
                && owner.getPet(pet.getName(), true) != null) {
            result.rejectValue("name", "duplicate", "already exists");
        }
        if (result.hasErrors()) {
            model.put("pet", pet);
            return VIEWS_PETS_CREATE_OR_UPDATE_FORM;
        }
        petClient.createPet(ownerId, pet);
        return "redirect:/owners/{ownerId}";
    }

    @GetMapping("/pets/{petId}/edit")
    public String initUpdateForm(@PathVariable("petId") int petId, ModelMap model) {
        PetDto pet = petClient.findPetById(petId);
        model.put("pet", pet);
        return VIEWS_PETS_CREATE_OR_UPDATE_FORM;
    }

    @PostMapping("/pets/{petId}/edit")
    public String processUpdateForm(@Valid PetDto pet,
                                    BindingResult result,
                                    @ModelAttribute("owner") OwnerDto owner,
                                    @PathVariable("ownerId") int ownerId,
                                    @PathVariable("petId") int petId,
                                    ModelMap model) {
        if (result.hasErrors()) {
            model.put("pet", pet);
            return VIEWS_PETS_CREATE_OR_UPDATE_FORM;
        }
        petClient.updatePet(ownerId, petId, pet);
        return "redirect:/owners/{ownerId}";
    }
}
