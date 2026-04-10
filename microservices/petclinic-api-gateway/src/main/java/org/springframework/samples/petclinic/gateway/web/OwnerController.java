package org.springframework.samples.petclinic.gateway.web;

import jakarta.validation.Valid;
import org.springframework.samples.petclinic.gateway.client.OwnerServiceClient;
import org.springframework.samples.petclinic.gateway.client.PetServiceClient;
import org.springframework.samples.petclinic.gateway.client.VisitServiceClient;
import org.springframework.samples.petclinic.gateway.dto.OwnerDto;
import org.springframework.samples.petclinic.gateway.dto.PetDto;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.validation.BindingResult;
import org.springframework.web.bind.WebDataBinder;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.ModelAndView;

import java.util.Collection;
import java.util.List;
import java.util.Map;

@Controller
public class OwnerController {

    private static final String VIEWS_OWNER_CREATE_OR_UPDATE_FORM = "owners/createOrUpdateOwnerForm";

    private final OwnerServiceClient ownerClient;
    private final PetServiceClient petClient;
    private final VisitServiceClient visitClient;

    public OwnerController(OwnerServiceClient ownerClient,
                           PetServiceClient petClient,
                           VisitServiceClient visitClient) {
        this.ownerClient = ownerClient;
        this.petClient = petClient;
        this.visitClient = visitClient;
    }

    @InitBinder
    public void setAllowedFields(WebDataBinder dataBinder) {
        dataBinder.setAllowedFields("firstName", "lastName", "address", "city", "telephone");
    }

    @GetMapping("/owners/new")
    public String initCreationForm(Map<String, Object> model) {
        model.put("owner", new OwnerDto());
        return VIEWS_OWNER_CREATE_OR_UPDATE_FORM;
    }

    @PostMapping("/owners/new")
    public String processCreationForm(@Valid OwnerDto owner, BindingResult result) {
        if (result.hasErrors()) {
            return VIEWS_OWNER_CREATE_OR_UPDATE_FORM;
        }
        OwnerDto created = ownerClient.createOwner(owner);
        return "redirect:/owners/" + created.getId();
    }

    @GetMapping("/owners/find")
    public String initFindForm(Map<String, Object> model) {
        model.put("owner", new OwnerDto());
        return "owners/findOwners";
    }

    @GetMapping("/owners")
    public String processFindForm(OwnerDto owner, BindingResult result, Map<String, Object> model) {
        String lastName = owner.getLastName();
        if (lastName == null) {
            lastName = "";
        }

        Collection<OwnerDto> results = ownerClient.findByLastName(lastName);
        if (results.isEmpty()) {
            result.rejectValue("lastName", "notFound", "not found");
            return "owners/findOwners";
        } else if (results.size() == 1) {
            OwnerDto found = results.iterator().next();
            return "redirect:/owners/" + found.getId();
        } else {
            model.put("selections", results);
            return "owners/ownersList";
        }
    }

    @GetMapping("/owners/{ownerId}/edit")
    public String initUpdateOwnerForm(@PathVariable("ownerId") int ownerId, Model model) {
        OwnerDto owner = ownerClient.findOwnerById(ownerId);
        model.addAttribute("owner", owner);
        return VIEWS_OWNER_CREATE_OR_UPDATE_FORM;
    }

    @PostMapping("/owners/{ownerId}/edit")
    public String processUpdateOwnerForm(@Valid OwnerDto owner, BindingResult result,
                                         @PathVariable("ownerId") int ownerId) {
        if (result.hasErrors()) {
            return VIEWS_OWNER_CREATE_OR_UPDATE_FORM;
        }
        owner.setId(ownerId);
        ownerClient.updateOwner(ownerId, owner);
        return "redirect:/owners/{ownerId}";
    }

    @GetMapping("/owners/{ownerId}")
    public ModelAndView showOwner(@PathVariable("ownerId") int ownerId) {
        ModelAndView mav = new ModelAndView("owners/ownerDetails");

        OwnerDto owner = ownerClient.findOwnerById(ownerId);
        List<PetDto> pets = petClient.findPetsByOwner(ownerId);
        for (PetDto pet : pets) {
            pet.setVisits(visitClient.findVisitsByPet(pet.getId()));
        }
        owner.setPets(pets);

        mav.addObject("owner", owner);
        return mav;
    }
}
