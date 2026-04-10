package org.springframework.samples.petclinic.gateway.web;

import org.springframework.samples.petclinic.gateway.client.VetServiceClient;
import org.springframework.samples.petclinic.gateway.dto.VetDto;
import org.springframework.samples.petclinic.gateway.dto.VetsDto;
import org.springframework.stereotype.Controller;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.ResponseBody;

import java.util.List;
import java.util.Map;

@Controller
public class VetController {

    private final VetServiceClient vetClient;

    public VetController(VetServiceClient vetClient) {
        this.vetClient = vetClient;
    }

    @GetMapping("/vets")
    public String showVetList(Map<String, Object> model) {
        VetsDto vets = new VetsDto();
        vets.getVetList().addAll(vetClient.findVets());
        model.put("vets", vets);
        return "vets/vetList";
    }

    @GetMapping("/vets.json")
    @ResponseBody
    public List<VetDto> showJsonVetList() {
        return vetClient.findVets();
    }
}
